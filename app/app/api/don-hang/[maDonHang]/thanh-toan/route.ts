import { NextRequest, NextResponse } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import {
  SQL_FUNC_LAY_VOUCHER_KHA_DUNG,
  SQL_FUNC_TINH_TONG_GIAM_GIA,
} from '@/app/lib/sqlQueries';

type RouteContext = {
  params: Promise<{ maDonHang: string }>;
};

interface VoucherSelection {
  MaVoucher: string;
  ID: number;
}

interface EligibleVoucherRow {
  MaVoucher: string;
  ID: number;
  CoTheApDung: boolean | number;
  MucGiamDuKien: number;
}

// Hoàn tất & thanh toán đơn hàng:
//  1) Dùng Hàm 2.4.b (fn_LayVoucherKhaDungChoDonHang) lọc voucher hợp lệ theo chi nhánh/sản phẩm/điều kiện
//  2) Dùng Hàm 2.4.a (fn_TinhTongGiamGiaDonHang) tính tổng giảm giá (hạng + voucher cộng dồn)
//  3) Đánh dấu VoucherCaNhan = 'DaSuDung', chốt DonHang = 'HoanThanh'/'DaThanhToan'
//  4) Cộng điểm vào KhachHang -> tự động kích hoạt trigger dbo.trg_KhachHang_DongBoHang (09_app_triggers.sql)
export async function POST(request: NextRequest, context: RouteContext) {
  const pool = await getPool();
  const transaction = new sql.Transaction(pool);
  let started = false;

  try {
    const { maDonHang: rawMa } = await context.params;
    const maDonHang = rawMa.trim().toUpperCase();
    const body = await request.json().catch(() => ({}));
    const selectedVouchers: VoucherSelection[] = Array.isArray(body.selectedVouchers)
      ? body.selectedVouchers
      : [];

    await transaction.begin();
    started = true;

    const orderRes = await new sql.Request(transaction)
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .query(`
        SELECT MaDonHang, MaKH, MaChiNhanh, PTThanhToan, DiaChiNhan,
               TrangThaiDon, TrangThaiThanhToan, CAST(TongTien AS FLOAT) AS TongTien
        FROM dbo.DonHang
        WHERE MaDonHang = @MaDonHang;
      `);

    const order = orderRes.recordset[0];
    if (!order) {
      await transaction.rollback();
      started = false;
      return NextResponse.json(
        { ok: false, message: `Không tìm thấy đơn hàng ${maDonHang}.` },
        { status: 404 }
      );
    }
    if (order.TrangThaiDon === 'HoanThanh' || order.TrangThaiThanhToan === 'DaThanhToan') {
      await transaction.rollback();
      started = false;
      return NextResponse.json(
        { ok: false, message: `Đơn hàng ${maDonHang} đã được hoàn thành / thanh toán trước đó.` },
        { status: 400 }
      );
    }
    const tongTien = Number(order.TongTien ?? 0);
    if (tongTien <= 0) {
      await transaction.rollback();
      started = false;
      return NextResponse.json(
        { ok: false, message: 'Đơn hàng chưa có món nào để thanh toán.' },
        { status: 400 }
      );
    }

    // 1. Lọc voucher hợp lệ bằng Hàm 2.4.b: dbo.fn_LayVoucherKhaDungChoDonHang
    const validSelected: { MaVoucher: string; ID: number; mucGiamDuKien: number }[] = [];
    if (selectedVouchers.length > 0 && order.MaKH) {
      const eligibleRes = await new sql.Request(transaction)
        .input('MaDonHang', sql.VarChar(20), maDonHang)
        .query<EligibleVoucherRow>(SQL_FUNC_LAY_VOUCHER_KHA_DUNG);

      const eligibleMap = new Map<string, EligibleVoucherRow>();
      for (const row of eligibleRes.recordset) {
        if (row.CoTheApDung === true || row.CoTheApDung === 1) {
          eligibleMap.set(`${row.MaVoucher.toUpperCase()}:${row.ID}`, row);
        }
      }

      const seen = new Set<string>();
      for (const sel of selectedVouchers) {
        const key = `${String(sel.MaVoucher).trim().toUpperCase()}:${Number(sel.ID)}`;
        if (seen.has(key)) continue;
        seen.add(key);
        const match = eligibleMap.get(key);
        if (match) {
          validSelected.push({
            MaVoucher: match.MaVoucher,
            ID: Number(match.ID),
            mucGiamDuKien: Number(match.MucGiamDuKien ?? 0),
          });
        }
      }
    }

    const danhSachVoucher = validSelected.map((v) => `${v.MaVoucher}:${v.ID}`).join(',');

    // 2. Tính tổng giảm giá bằng Hàm 2.4.a: dbo.fn_TinhTongGiamGiaDonHang
    // Chạy tuần tự trên cùng một sql.Transaction để tránh lỗi EREQINPROG của tedious/mssql
    const giamHangRes = await new sql.Request(transaction)
      .input('MaKH', sql.VarChar(20), order.MaKH ?? null)
      .input('TongTien', sql.Decimal(18, 2), tongTien)
      .input('DanhSachVoucher', sql.NVarChar(sql.MAX), null)
      .query(SQL_FUNC_TINH_TONG_GIAM_GIA);

    const tongGiamRes = await new sql.Request(transaction)
      .input('MaKH', sql.VarChar(20), order.MaKH ?? null)
      .input('TongTien', sql.Decimal(18, 2), tongTien)
      .input('DanhSachVoucher', sql.NVarChar(sql.MAX), danhSachVoucher || null)
      .query(SQL_FUNC_TINH_TONG_GIAM_GIA);

    const giamHang = Number(giamHangRes.recordset[0]?.TongTienGiam ?? 0);
    const tongTienGiam = Number(tongGiamRes.recordset[0]?.TongTienGiam ?? 0);
    const finalPay = Math.max(0, tongTien - tongTienGiam);
    const earnedPoints = order.MaKH ? Math.floor(finalPay / 10000) : 0;

    // 3. Ghi nhận VoucherCaNhan đã sử dụng (tôn trọng trần số tiền còn lại như fn_TinhTongGiamGiaDonHang)
    let conLai = Math.max(0, tongTien - giamHang);
    const appliedVouchers: { MaVoucher: string; ID: number; SoTienThucGiam: number }[] = [];
    for (const v of validSelected) {
      if (conLai <= 0) break;
      const thucGiam = Math.min(conLai, v.mucGiamDuKien);
      conLai -= thucGiam;

      const updateVoucherRes = await new sql.Request(transaction)
        .input('MaVoucher', sql.VarChar(30), v.MaVoucher)
        .input('ID', sql.Int, v.ID)
        .input('MaDonHang', sql.VarChar(20), maDonHang)
        .input('SoTienThucGiam', sql.Decimal(18, 2), thucGiam)
        .query(`
          UPDATE dbo.VoucherCaNhan
          SET TrangThai = 'DaSuDung',
              MaDonHang = @MaDonHang,
              SoTienThucGiam = @SoTienThucGiam
          WHERE MaVoucher = @MaVoucher
            AND ID = @ID
            AND TrangThai = 'ChuaSuDung';
        `);

      if ((updateVoucherRes.rowsAffected?.[0] ?? 0) !== 1) {
        await transaction.rollback();
        started = false;
        return NextResponse.json(
          {
            ok: false,
            message: `Voucher ${v.MaVoucher} #${v.ID} đã được sử dụng hoặc không còn hợp lệ.`,
          },
          { status: 409 }
        );
      }

      appliedVouchers.push({ MaVoucher: v.MaVoucher, ID: v.ID, SoTienThucGiam: thucGiam });
    }

    // 4. Chốt trạng thái DonHang
    const ptThanhToan = body.PTThanhToan ? String(body.PTThanhToan).trim() : order.PTThanhToan;
    const diaChiNhan =
      body.DiaChiNhan !== undefined
        ? body.DiaChiNhan
          ? String(body.DiaChiNhan).trim()
          : null
        : order.DiaChiNhan;

    await new sql.Request(transaction)
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .input('PTThanhToan', sql.VarChar(20), ptThanhToan)
      .input('DiaChiNhan', sql.NVarChar(255), diaChiNhan)
      .input('DiemNhan', sql.Int, earnedPoints)
      .query(`
        UPDATE dbo.DonHang
        SET TrangThaiDon        = 'HoanThanh',
            TrangThaiThanhToan  = 'DaThanhToan',
            PTThanhToan         = @PTThanhToan,
            DiaChiNhan          = @DiaChiNhan,
            DiemThuongNhanDuoc  = @DiemNhan,
            DiemTichLuyNhanDuoc = @DiemNhan
        WHERE MaDonHang = @MaDonHang;
      `);

    // 5. Cộng điểm hội viên -> kích hoạt trigger bổ trợ dbo.trg_KhachHang_DongBoHang
    if (order.MaKH && earnedPoints > 0) {
      await new sql.Request(transaction)
        .input('MaKH', sql.VarChar(20), order.MaKH)
        .input('DiemNhan', sql.Int, earnedPoints)
        .query(`
          UPDATE dbo.KhachHang
          SET DiemThuong  = DiemThuong + @DiemNhan,
              DiemTichLuy = DiemTichLuy + @DiemNhan
          WHERE MaKH = @MaKH;
        `);
    }

    await transaction.commit();
    started = false;

    return NextResponse.json({
      ok: true,
      data: {
        MaDonHang: maDonHang,
        TongTien: tongTien,
        GiamHang: giamHang,
        TongTienGiam: tongTienGiam,
        TienThucTra: finalPay,
        DiemNhanDuoc: earnedPoints,
        AppliedVouchers: appliedVouchers,
      },
      message: `Thanh toán đơn ${maDonHang} thành công! Thực trả: ${finalPay.toLocaleString('vi-VN')}đ (+${earnedPoints} điểm).`,
    });
  } catch (err) {
    if (started) {
      try {
        await transaction.rollback();
      } catch {
        // Bỏ qua lỗi rollback nếu giao dịch đã bị đóng bởi SQL Server
      }
    }
    return sqlErrorResponse(err);
  }
}
