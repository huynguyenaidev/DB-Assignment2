import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import {
  SQL_EXEC_DELETE_SAN_PHAM,
  SQL_EXEC_INSERT_SAN_PHAM,
  SQL_EXEC_UPDATE_SAN_PHAM,
  SQL_QUERY_1_DO_UONG_CHI_NHANH,
  SQL_QUERY_3_THONG_KE_DANH_MUC,
} from '@/app/lib/sqlQueries';

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

function parseOptionalDate(val: unknown): { ok: true; value: string | null } | { ok: false } {
  if (val === undefined || val === null) return { ok: true, value: null };
  const s = String(val).trim();
  if (!s) return { ok: true, value: null };
  if (!DATE_RE.test(s)) return { ok: false };
  return { ok: true, value: s };
}

function parseOptionalNumber(
  val: unknown,
  fallback: number | null
): { ok: true; value: number | null } | { ok: false } {
  if (val === undefined || val === null || val === '') return { ok: true, value: fallback };
  const n = Number(val);
  if (!Number.isFinite(n)) return { ok: false };
  return { ok: true, value: n };
}

export async function GET(request: NextRequest) {
  await connection();
  try {
    const pool = await getPool();
    const { searchParams } = new URL(request.url);
    const mode = searchParams.get('mode');

    // Tận dụng trực tiếp Câu truy vấn 1 (04_queries.sql) khi lọc thức uống đang mở bán theo chi nhánh
    if (mode === 'drinks') {
      const maChiNhanh = (searchParams.get('maChiNhanh') ?? 'CN01').trim();
      const res = await pool
        .request()
        .input('MaChiNhanh', sql.VarChar(20), maChiNhanh)
        .query(SQL_QUERY_1_DO_UONG_CHI_NHANH);
      return NextResponse.json({ ok: true, data: res.recordset });
    }

    // Tận dụng trực tiếp Câu truy vấn 3 (04_queries.sql) khi xem thống kê khoảng giá theo danh mục
    if (mode === 'stats') {
      const tuNgay = searchParams.get('tuNgay') ?? '2026-01-01';
      const denNgay = searchParams.get('denNgay') ?? '2027-01-01';
      const res = await pool
        .request()
        .input('TuNgay', sql.Date, tuNgay)
        .input('DenNgay', sql.Date, denNgay)
        .query(SQL_QUERY_3_THONG_KE_DANH_MUC);
      return NextResponse.json({ ok: true, data: res.recordset });
    }

    // Danh sách sản phẩm đầy đủ kèm giá hiệu lực hiện tại (LichSuGia) và phân loại bảng con
    const [sanPhamRes, danhMucRes] = await Promise.all([
      pool.request().query(`
        SELECT
          sp.MaSanPham,
          sp.size,
          sp.TenSanPham,
          ISNULL(sp.MoTa, N'') AS MoTa,
          CAST(sp.GiaGiamThem AS FLOAT) AS GiaGiamThem,
          ISNULL(sp.Nhan, N'') AS Nhan,
          sp.MaDanhMuc,
          CAST(ISNULL(gia.MucGiaApDung, 0) AS FLOAT) AS MucGiaApDung,
          CASE
            WHEN du.MaSanPham IS NOT NULL THEN 'DoUong'
            WHEN da.MaSanPham IS NOT NULL THEN 'DoAn'
            WHEN tp.MaSanPham IS NOT NULL THEN 'Topping'
            WHEN cb.MaCombo   IS NOT NULL THEN 'Combo'
            ELSE 'DoUong'
          END AS LoaiSP,
          du.DungTich,
          CAST(da.DinhLuong AS FLOAT) AS DinhLuong,
          da.NgayNhap,
          da.HanSuDung,
          da.CachBaoQuan,
          CAST(tp.TrongLuong AS FLOAT) AS TrongLuong,
          img.HinhAnh
        FROM dbo.SanPham AS sp
        LEFT JOIN dbo.DoUong  AS du ON sp.MaSanPham = du.MaSanPham AND sp.size = du.size
        LEFT JOIN dbo.DoAn    AS da ON sp.MaSanPham = da.MaSanPham AND sp.size = da.size
        LEFT JOIN dbo.Topping AS tp ON sp.MaSanPham = tp.MaSanPham AND sp.size = tp.size
        LEFT JOIN dbo.Combo   AS cb ON sp.MaSanPham = cb.MaCombo   AND sp.size = cb.size
        OUTER APPLY (
          SELECT TOP (1) lg.MucGiaApDung
          FROM dbo.LichSuGia AS lg
          WHERE lg.MaSanPham = sp.MaSanPham
            AND lg.size = sp.size
            AND lg.NgayCoHieuLuc <= CAST(GETDATE() AS DATE)
          ORDER BY lg.NgayCoHieuLuc DESC
        ) AS gia
        OUTER APPLY (
          SELECT TOP (1) h.HinhAnh
          FROM dbo.HinhAnh_SanPham AS h
          WHERE h.MaSanPham = sp.MaSanPham AND h.size = sp.size
          ORDER BY h.HinhAnh ASC
        ) AS img
        ORDER BY sp.MaSanPham, sp.size;
      `),
      pool.request().query(`
        SELECT MaDanhMuc, TenDanhMuc, ISNULL(MoTa, N'') AS MoTa
        FROM dbo.DanhMuc
        ORDER BY MaDanhMuc;
      `),
    ]);

    return NextResponse.json({
      ok: true,
      data: sanPhamRes.recordset,
      danhMucs: danhMucRes.recordset,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

// Mục 2.1.a — Gọi thủ tục dbo.sp_InsertSanPham (05_procedures.sql)
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();

    const giaGiamThem = parseOptionalNumber(body.GiaGiamThem, 0);
    const mucGiaApDung = parseOptionalNumber(body.MucGiaApDung, null);
    const dungTich = parseOptionalNumber(body.DungTich, 350);
    const dinhLuong = parseOptionalNumber(body.DinhLuong, 100.0);
    const trongLuong = parseOptionalNumber(body.TrongLuong, 30.0);
    const ngayNhap = parseOptionalDate(body.NgayNhap);
    const hanSuDung = parseOptionalDate(body.HanSuDung);

    if (
      !giaGiamThem.ok ||
      !mucGiaApDung.ok ||
      !dungTich.ok ||
      !dinhLuong.ok ||
      !trongLuong.ok ||
      !ngayNhap.ok ||
      !hanSuDung.ok
    ) {
      return NextResponse.json(
        { ok: false, message: 'Giá trị số hoặc định dạng ngày (YYYY-MM-DD) không hợp lệ.' },
        { status: 400 }
      );
    }

    const pool = await getPool();

    const result = await pool
      .request()
      .input('MaSanPham', sql.VarChar(20), body.MaSanPham ?? null)
      .input('size', sql.VarChar(20), body.size ?? null)
      .input('TenSanPham', sql.NVarChar(150), body.TenSanPham ?? null)
      .input('MoTa', sql.NVarChar(500), body.MoTa ? String(body.MoTa) : null)
      .input('GiaGiamThem', sql.Decimal(18, 2), giaGiamThem.value)
      .input('Nhan', sql.NVarChar(50), body.Nhan ? String(body.Nhan) : null)
      .input('MaDanhMuc', sql.VarChar(20), body.MaDanhMuc ?? null)
      .input('MucGiaApDung', sql.Decimal(18, 2), mucGiaApDung.value)
      .input('LoaiSP', sql.VarChar(20), body.LoaiSP ?? null)
      .input('DungTich', sql.Int, dungTich.value)
      .input('DinhLuong', sql.Decimal(10, 2), dinhLuong.value)
      .input('NgayNhap', sql.Date, ngayNhap.value)
      .input('HanSuDung', sql.Date, hanSuDung.value)
      .input('CachBaoQuan', sql.NVarChar(255), body.CachBaoQuan ? String(body.CachBaoQuan) : null)
      .input('TrongLuong', sql.Decimal(10, 2), trongLuong.value)
      .query(SQL_EXEC_INSERT_SAN_PHAM);

    const created = result.recordset[0] ?? null;
    const hinhAnh =
      typeof body.HinhAnh === 'string' && body.HinhAnh.trim() !== ''
        ? body.HinhAnh.trim().slice(0, 500)
        : null;

    if (hinhAnh) {
      const createdMa = created?.MaSanPham ?? String(body.MaSanPham ?? '').trim().toUpperCase();
      const createdSize = created?.size ?? String(body.size ?? '').trim();
      await pool
        .request()
        .input('MaSanPham', sql.VarChar(20), createdMa)
        .input('size', sql.VarChar(20), createdSize)
        .input('HinhAnh', sql.VarChar(500), hinhAnh)
        .query(`
          IF NOT EXISTS (
            SELECT 1 FROM dbo.HinhAnh_SanPham
            WHERE MaSanPham = @MaSanPham AND size = @size AND HinhAnh = @HinhAnh
          )
          BEGIN
            INSERT INTO dbo.HinhAnh_SanPham (MaSanPham, size, HinhAnh)
            VALUES (@MaSanPham, @size, @HinhAnh);
          END
        `);
    }

    return NextResponse.json(
      {
        ok: true,
        data: created ? { ...created, HinhAnh: hinhAnh } : null,
        message: `Đã thêm sản phẩm ${created?.TenSanPham ?? body.MaSanPham} (${created?.size ?? body.size}) thành công.`,
      },
      { status: 201 }
    );
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

// Mục 2.1.b — Gọi thủ tục dbo.sp_UpdateSanPham (05_procedures.sql)
export async function PUT(request: NextRequest) {
  try {
    const body = await request.json();

    const giaGiamThem = parseOptionalNumber(body.GiaGiamThem, 0);
    const mucGiaApDung = parseOptionalNumber(body.MucGiaApDung, null);
    if (!giaGiamThem.ok || !mucGiaApDung.ok) {
      return NextResponse.json(
        { ok: false, message: 'Giá niêm yết hoặc giá giảm thêm không hợp lệ.' },
        { status: 400 }
      );
    }

    const pool = await getPool();

    const result = await pool
      .request()
      .input('MaSanPham', sql.VarChar(20), body.MaSanPham ?? null)
      .input('size', sql.VarChar(20), body.size ?? null)
      .input('TenSanPham', sql.NVarChar(150), body.TenSanPham ?? null)
      .input('MoTa', sql.NVarChar(500), body.MoTa ? String(body.MoTa) : null)
      .input('GiaGiamThem', sql.Decimal(18, 2), giaGiamThem.value)
      .input('Nhan', sql.NVarChar(50), body.Nhan ? String(body.Nhan) : null)
      .input('MaDanhMuc', sql.VarChar(20), body.MaDanhMuc ?? null)
      .input('MucGiaApDung', sql.Decimal(18, 2), mucGiaApDung.value)
      .query(SQL_EXEC_UPDATE_SAN_PHAM);

    const updated = result.recordset[0] ?? null;

    if (body.HinhAnh !== undefined) {
      const nextImg =
        typeof body.HinhAnh === 'string' && body.HinhAnh.trim() !== ''
          ? body.HinhAnh.trim().slice(0, 500)
          : null;
      const oldImg =
        typeof body.OldHinhAnh === 'string' && body.OldHinhAnh.trim() !== ''
          ? body.OldHinhAnh.trim().slice(0, 500)
          : null;

      if (nextImg !== oldImg) {
        const updatedMa = updated?.MaSanPham ?? String(body.MaSanPham ?? '').trim().toUpperCase();
        const updatedSize = updated?.size ?? String(body.size ?? '').trim();

        await pool
          .request()
          .input('MaSanPham', sql.VarChar(20), updatedMa)
          .input('size', sql.VarChar(20), updatedSize)
          .query(`
            DELETE FROM dbo.HinhAnh_SanPham
            WHERE MaSanPham = @MaSanPham AND size = @size;
          `);

        if (nextImg) {
          await pool
            .request()
            .input('MaSanPham', sql.VarChar(20), updatedMa)
            .input('size', sql.VarChar(20), updatedSize)
            .input('HinhAnh', sql.VarChar(500), nextImg)
            .query(`
              INSERT INTO dbo.HinhAnh_SanPham (MaSanPham, size, HinhAnh)
              VALUES (@MaSanPham, @size, @HinhAnh);
            `);
        }
      }
    }

    return NextResponse.json({
      ok: true,
      data: updated,
      message: `Đã cập nhật ${updated?.TenSanPham ?? body.MaSanPham} (${updated?.size ?? body.size}) thành công.`,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

// Mục 2.1.c — Gọi thủ tục dbo.sp_DeleteSanPham (05_procedures.sql)
export async function DELETE(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    let maSanPham = searchParams.get('maSanPham');
    let size = searchParams.get('size');

    if (!maSanPham || !size) {
      try {
        const body = await request.json();
        maSanPham = maSanPham ?? body.MaSanPham;
        size = size ?? body.size;
      } catch {
        // Không có JSON body
      }
    }

    const pool = await getPool();
    const result = await pool
      .request()
      .input('MaSanPham', sql.VarChar(20), maSanPham ?? null)
      .input('size', sql.VarChar(20), size ?? null)
      .query(SQL_EXEC_DELETE_SAN_PHAM);

    const deleted = result.recordset[0] ?? null;
    return NextResponse.json({
      ok: true,
      data: deleted,
      message: deleted?.ThongBao ?? `Đã xóa sản phẩm (${maSanPham}, ${size}).`,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
