import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import {
  SQL_DELETE_DONG_DON_HANG,
  SQL_INSERT_DONG_DON_HANG,
  SQL_UPDATE_DONG_DON_HANG,
} from '@/app/lib/sqlQueries';

type RouteContext = {
  params: Promise<{ maDonHang: string }>;
};

async function fetchOrderSnapshot(maDonHang: string) {
  const pool = await getPool();
  const [orderRes, linesRes] = await Promise.all([
    pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .query(`
        SELECT
          MaDonHang,
          CONVERT(VARCHAR(19), ThoiGianDat, 120) AS ThoiGianDat,
          KenhDatHang,
          PTThanhToan,
          TrangThaiDon,
          TrangThaiThanhToan,
          DiaChiNhan,
          DiemThuongNhanDuoc,
          DiemTichLuyNhanDuoc,
          CAST(TongTien AS FLOAT) AS TongTien,
          MaKH,
          MaNV,
          MaChiNhanh
        FROM dbo.DonHang
        WHERE MaDonHang = @MaDonHang;
      `),
    pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .query(`
        SELECT
          ddh.MaDonHang,
          ddh.STTDong,
          ddh.SoLuong,
          CAST(ddh.DonGia AS FLOAT) AS DonGia,
          ISNULL(ddh.GhiChu, N'') AS GhiChu,
          ddh.MaSanPham,
          ddh.size,
          sp.TenSanPham
        FROM dbo.DongDonHang AS ddh
        INNER JOIN dbo.SanPham AS sp
          ON ddh.MaSanPham = sp.MaSanPham AND ddh.size = sp.size
        WHERE ddh.MaDonHang = @MaDonHang
        ORDER BY ddh.STTDong ASC;
      `),
  ]);

  return {
    donHang: orderRes.recordset[0] ?? null,
    dongDonHangs: linesRes.recordset,
  };
}

export async function GET(_request: NextRequest, context: RouteContext) {
  await connection();
  try {
    const { maDonHang } = await context.params;
    const snapshot = await fetchOrderSnapshot(maDonHang.trim().toUpperCase());
    if (!snapshot.donHang) {
      return NextResponse.json(
        { ok: false, message: `Không tìm thấy đơn hàng ${maDonHang}.` },
        { status: 404 }
      );
    }
    return NextResponse.json({ ok: true, data: snapshot });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

// Mục 2.2.b (INSERT) — Kích hoạt trigger dbo.trg_DongDonHang_CapNhatTongTien
export async function POST(request: NextRequest, context: RouteContext) {
  try {
    const { maDonHang: rawMa } = await context.params;
    const maDonHang = rawMa.trim().toUpperCase();
    const body = await request.json();

    const maSanPham = String(body.MaSanPham ?? '').trim().toUpperCase();
    const size = String(body.size ?? '').trim();
    const soLuong = Number(body.SoLuong ?? 1);
    const ghiChu = body.GhiChu ? String(body.GhiChu).trim() : null;

    if (!Number.isInteger(soLuong)) {
      return NextResponse.json(
        { ok: false, message: 'Số lượng món (SoLuong) phải là số nguyên hợp lệ.' },
        { status: 400 }
      );
    }

    const pool = await getPool();

    // Kiểm tra sản phẩm đang mở bán ('ConMon') tại chi nhánh của đơn hàng (nếu đơn chưa chốt;
    // đơn đã HoanThanh/DaThanhToan vẫn đi tới INSERT để Trigger 2.2.b trả mã lỗi 50041)
    const orderInfoRes = await pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .query(`
        SELECT MaChiNhanh, TrangThaiDon, TrangThaiThanhToan
        FROM dbo.DonHang
        WHERE MaDonHang = @MaDonHang;
      `);
    const orderInfo = orderInfoRes.recordset[0];
    if (
      orderInfo &&
      orderInfo.TrangThaiDon !== 'HoanThanh' &&
      orderInfo.TrangThaiThanhToan !== 'DaThanhToan'
    ) {
      const branchSpRes = await pool
        .request()
        .input('MaChiNhanh', sql.VarChar(20), orderInfo.MaChiNhanh)
        .input('MaSanPham', sql.VarChar(20), maSanPham)
        .input('size', sql.VarChar(20), size)
        .query(`
          SELECT TrangThai
          FROM dbo.ChiNhanhBaoGomSP
          WHERE MaChiNhanh = @MaChiNhanh
            AND MaSanPham = @MaSanPham
            AND size = @size;
        `);
      if (branchSpRes.recordset.length === 0 || branchSpRes.recordset[0].TrangThai !== 'ConMon') {
        return NextResponse.json(
          {
            ok: false,
            message: `Sản phẩm (${maSanPham} - ${size}) hiện không mở bán hoặc đã tạm hết tại chi nhánh ${orderInfo.MaChiNhanh}.`,
          },
          { status: 400 }
        );
      }
    }

    // Lấy đơn giá hiệu lực hiện tại từ LichSuGia & SanPham (nếu client không truyền DonGia)
    let donGia: number;
    if (body.DonGia !== undefined && body.DonGia !== null) {
      donGia = Number(body.DonGia);
      if (!Number.isFinite(donGia)) {
        return NextResponse.json(
          { ok: false, message: 'Đơn giá (DonGia) không hợp lệ.' },
          { status: 400 }
        );
      }
    } else {
      const priceRes = await pool
        .request()
        .input('MaSanPham', sql.VarChar(20), maSanPham)
        .input('size', sql.VarChar(20), size)
        .query(`
          SELECT TOP (1)
            CAST(CASE WHEN lg.MucGiaApDung - sp.GiaGiamThem > 0
                      THEN lg.MucGiaApDung - sp.GiaGiamThem ELSE 0 END AS FLOAT) AS DonGia
          FROM dbo.SanPham AS sp
          INNER JOIN dbo.LichSuGia AS lg
            ON sp.MaSanPham = lg.MaSanPham AND sp.size = lg.size
          WHERE sp.MaSanPham = @MaSanPham
            AND sp.size = @size
            AND lg.NgayCoHieuLuc <= CAST(GETDATE() AS DATE)
          ORDER BY lg.NgayCoHieuLuc DESC;
        `);
      if (priceRes.recordset.length === 0) {
        return NextResponse.json(
          { ok: false, message: `Không tìm thấy sản phẩm hoặc bảng giá cho (${maSanPham}, ${size}).` },
          { status: 404 }
        );
      }
      donGia = Number(priceRes.recordset[0].DonGia);
    }

    const sttRes = await pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .query(`
        SELECT ISNULL(MAX(STTDong), 0) + 1 AS NextSTT
        FROM dbo.DongDonHang
        WHERE MaDonHang = @MaDonHang;
      `);
    const sttDong = body.STTDong ? Number(body.STTDong) : Number(sttRes.recordset[0].NextSTT);

    // Thực thi INSERT trực tiếp — KHÔNG cập nhật DonHang.TongTien ở BE để Trigger 2.2.b tự tính
    await pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .input('STTDong', sql.Int, sttDong)
      .input('SoLuong', sql.Int, soLuong)
      .input('DonGia', sql.Decimal(18, 2), donGia)
      .input('GhiChu', sql.NVarChar(255), ghiChu)
      .input('MaSanPham', sql.VarChar(20), maSanPham)
      .input('size', sql.VarChar(20), size)
      .query(SQL_INSERT_DONG_DON_HANG);

    const snapshot = await fetchOrderSnapshot(maDonHang);
    return NextResponse.json(
      {
        ok: true,
        data: snapshot,
        message: `Đã thêm (${maSanPham} - ${size}) vào ${maDonHang}. Trigger đã cập nhật TongTien = ${Number(snapshot.donHang?.TongTien ?? 0).toLocaleString('vi-VN')}đ.`,
      },
      { status: 201 }
    );
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

// Mục 2.2.b (UPDATE / DELETE nếu SoLuong <= 0) — Kích hoạt trigger dbo.trg_DongDonHang_CapNhatTongTien
export async function PATCH(request: NextRequest, context: RouteContext) {
  try {
    const { maDonHang: rawMa } = await context.params;
    const maDonHang = rawMa.trim().toUpperCase();
    const body = await request.json();

    const sttDong = Number(body.STTDong);
    const soLuong = Number(body.SoLuong);
    const ghiChu = body.GhiChu !== undefined ? (body.GhiChu ? String(body.GhiChu) : null) : null;

    if (!Number.isInteger(sttDong) || sttDong <= 0 || !Number.isInteger(soLuong)) {
      return NextResponse.json(
        { ok: false, message: 'Thiếu STTDong hoặc SoLuong hợp lệ.' },
        { status: 400 }
      );
    }

    const pool = await getPool();

    if (soLuong <= 0) {
      await pool
        .request()
        .input('MaDonHang', sql.VarChar(20), maDonHang)
        .input('STTDong', sql.Int, sttDong)
        .query(SQL_DELETE_DONG_DON_HANG);
    } else {
      await pool
        .request()
        .input('MaDonHang', sql.VarChar(20), maDonHang)
        .input('STTDong', sql.Int, sttDong)
        .input('SoLuong', sql.Int, soLuong)
        .input('GhiChu', sql.NVarChar(255), ghiChu)
        .query(SQL_UPDATE_DONG_DON_HANG);
    }

    const snapshot = await fetchOrderSnapshot(maDonHang);
    return NextResponse.json({
      ok: true,
      data: snapshot,
      message: `Đã cập nhật dòng #${sttDong} của ${maDonHang}. Trigger đã cập nhật TongTien = ${Number(snapshot.donHang?.TongTien ?? 0).toLocaleString('vi-VN')}đ.`,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

// Mục 2.2.b (DELETE) — Kích hoạt trigger dbo.trg_DongDonHang_CapNhatTongTien
export async function DELETE(request: NextRequest, context: RouteContext) {
  try {
    const { maDonHang: rawMa } = await context.params;
    const maDonHang = rawMa.trim().toUpperCase();

    const { searchParams } = new URL(request.url);
    let sttRaw = searchParams.get('sttDong');
    if (!sttRaw) {
      try {
        const body = await request.json();
        sttRaw = body.STTDong !== undefined ? String(body.STTDong) : null;
      } catch {
        // Không có JSON body
      }
    }

    const sttDong = Number(sttRaw);
    if (!sttDong) {
      return NextResponse.json(
        { ok: false, message: 'Thiếu STTDong cần xóa.' },
        { status: 400 }
      );
    }

    const pool = await getPool();
    await pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .input('STTDong', sql.Int, sttDong)
      .query(SQL_DELETE_DONG_DON_HANG);

    const snapshot = await fetchOrderSnapshot(maDonHang);
    return NextResponse.json({
      ok: true,
      data: snapshot,
      message: `Đã xóa dòng #${sttDong} khỏi ${maDonHang}. Trigger đã cập nhật TongTien = ${Number(snapshot.donHang?.TongTien ?? 0).toLocaleString('vi-VN')}đ.`,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
