import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import {
  SQL_INDEX_3_LICH_SU_DON_KH,
  SQL_INSERT_DON_HANG,
  SQL_QUERY_4_TONG_HOP_DON_DA_THANH_TOAN,
} from '@/app/lib/sqlQueries';

export async function GET(request: NextRequest) {
  await connection();
  try {
    const pool = await getPool();
    const { searchParams } = new URL(request.url);
    const mode = searchParams.get('mode');
    const maKH = searchParams.get('maKH');

    // Tận dụng trực tiếp Câu truy vấn 4 (04_queries.sql)
    if (mode === 'paid-summary') {
      const res = await pool.request().query(SQL_QUERY_4_TONG_HOP_DON_DA_THANH_TOAN);
      return NextResponse.json({ ok: true, data: res.recordset });
    }

    // Tận dụng trực tiếp truy vấn của Chỉ mục 3 (test_1_2.sql -> IX_DonHang_MaKH_ThoiGianDat)
    if (mode === 'recent' && maKH) {
      const res = await pool
        .request()
        .input('MaKH', sql.VarChar(20), maKH.trim())
        .query(SQL_INDEX_3_LICH_SU_DON_KH);
      return NextResponse.json({ ok: true, data: res.recordset });
    }

    const reqDon = pool.request();
    let whereClause = '';
    if (maKH) {
      reqDon.input('MaKH', sql.VarChar(20), maKH.trim());
      whereClause = 'WHERE MaKH = @MaKH';
    }

    const [donRes, dongRes] = await Promise.all([
      reqDon.query(`
        SELECT
          MaDonHang,
          CONVERT(VARCHAR(19), ThoiGianDat, 120) AS ThoiGianDat,
          KenhDatHang,
          PTThanhToan,
          TrangThaiDon,
          TrangThaiThanhToan,
          DiaChiNhan,
          SoSao,
          NoiDungDanhGia,
          CONVERT(VARCHAR(19), ThoiGianDanhGia, 120) AS ThoiGianDanhGia,
          DiemThuongNhanDuoc,
          DiemTichLuyNhanDuoc,
          CAST(TongTien AS FLOAT) AS TongTien,
          MaKH,
          MaNV,
          MaChiNhanh
        FROM dbo.DonHang
        ${whereClause}
        ORDER BY ThoiGianDat DESC, MaDonHang DESC;
      `),
      pool.request().query(`
        SELECT
          MaDonHang,
          STTDong,
          SoLuong,
          CAST(DonGia AS FLOAT) AS DonGia,
          ISNULL(GhiChu, N'') AS GhiChu,
          MaSanPham,
          size
        FROM dbo.DongDonHang
        ORDER BY MaDonHang, STTDong;
      `),
    ]);

    return NextResponse.json({
      ok: true,
      data: donRes.recordset,
      dongDonHangs: dongRes.recordset,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const pool = await getPool();

    const kenhDatHang = String(body.KenhDatHang ?? 'UngDung').trim();
    const ptThanhToan = String(body.PTThanhToan ?? 'ChuyenKhoan').trim();
    const maChiNhanh = String(body.MaChiNhanh ?? 'CN01').trim();
    const maKH = body.MaKH ? String(body.MaKH).trim() : null;
    // CK_DonHang_NguoiDat yêu cầu (MaKH IS NOT NULL OR MaNV IS NOT NULL)
    const maNV = body.MaNV ? String(body.MaNV).trim() : maKH ? null : 'NV01';
    const diaChiNhan = body.DiaChiNhan ? String(body.DiaChiNhan).trim() : null;

    let maDonHang = body.MaDonHang ? String(body.MaDonHang).trim().toUpperCase() : '';
    if (!maDonHang) {
      const nextNumRes = await pool.request().query(`
        SELECT ISNULL(MAX(TRY_CAST(SUBSTRING(MaDonHang, 3, 20) AS INT)), 0) + 1 AS NextNum
        FROM dbo.DonHang
        WHERE MaDonHang LIKE 'DH[0-9]%';
      `);
      const nextNum = Number(nextNumRes.recordset[0]?.NextNum ?? 1);
      maDonHang = `DH${String(nextNum).padStart(3, '0')}`;
    }

    await pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang)
      .input('KenhDatHang', sql.VarChar(20), kenhDatHang)
      .input('PTThanhToan', sql.VarChar(20), ptThanhToan)
      .input('DiaChiNhan', sql.NVarChar(255), diaChiNhan)
      .input('MaKH', sql.VarChar(20), maKH)
      .input('MaNV', sql.VarChar(20), maNV)
      .input('MaChiNhanh', sql.VarChar(20), maChiNhanh)
      .query(SQL_INSERT_DON_HANG);

    const createdRes = await pool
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
      `);

    return NextResponse.json(
      {
        ok: true,
        data: createdRes.recordset[0],
        message: `Đã khởi tạo đơn hàng ${maDonHang} (TongTien = 0đ).`,
      },
      { status: 201 }
    );
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
