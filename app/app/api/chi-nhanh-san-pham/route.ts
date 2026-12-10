import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';

export async function GET(request: NextRequest) {
  await connection();
  try {
    const pool = await getPool();
    const { searchParams } = new URL(request.url);
    const maChiNhanh = searchParams.get('maChiNhanh');

    const req = pool.request();
    let query = `
      SELECT MaChiNhanh, MaSanPham, size, TrangThai
      FROM dbo.ChiNhanhBaoGomSP
    `;
    if (maChiNhanh) {
      req.input('MaChiNhanh', sql.VarChar(20), maChiNhanh.trim());
      query += ` WHERE MaChiNhanh = @MaChiNhanh`;
    }
    query += ` ORDER BY MaChiNhanh, MaSanPham, size;`;

    const result = await req.query(query);
    return NextResponse.json({ ok: true, data: result.recordset });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

export async function PUT(request: NextRequest) {
  try {
    const body = await request.json();
    const maChiNhanh = String(body.MaChiNhanh ?? '').trim();
    const maSanPham = String(body.MaSanPham ?? '').trim();
    const size = String(body.size ?? '').trim();
    const status = String(body.status ?? body.TrangThai ?? '').trim();

    if (!maChiNhanh || !maSanPham || !size) {
      return NextResponse.json(
        { ok: false, message: 'Thiếu thông tin MaChiNhanh, MaSanPham hoặc size.' },
        { status: 400 }
      );
    }

    const pool = await getPool();

    if (status === 'KhongBan') {
      await pool
        .request()
        .input('MaChiNhanh', sql.VarChar(20), maChiNhanh)
        .input('MaSanPham', sql.VarChar(20), maSanPham)
        .input('size', sql.VarChar(20), size)
        .query(`
          DELETE FROM dbo.ChiNhanhBaoGomSP
          WHERE MaChiNhanh = @MaChiNhanh AND MaSanPham = @MaSanPham AND size = @size;
        `);

      return NextResponse.json({
        ok: true,
        message: `Đã ngưng bán (${maSanPham} - ${size}) tại chi nhánh ${maChiNhanh}.`,
      });
    }

    await pool
      .request()
      .input('MaChiNhanh', sql.VarChar(20), maChiNhanh)
      .input('MaSanPham', sql.VarChar(20), maSanPham)
      .input('size', sql.VarChar(20), size)
      .input('TrangThai', sql.VarChar(20), status)
      .query(`
        IF EXISTS (
          SELECT 1 FROM dbo.ChiNhanhBaoGomSP
          WHERE MaChiNhanh = @MaChiNhanh AND MaSanPham = @MaSanPham AND size = @size
        )
        BEGIN
          UPDATE dbo.ChiNhanhBaoGomSP
          SET TrangThai = @TrangThai
          WHERE MaChiNhanh = @MaChiNhanh AND MaSanPham = @MaSanPham AND size = @size;
        END
        ELSE
        BEGIN
          INSERT INTO dbo.ChiNhanhBaoGomSP (MaChiNhanh, MaSanPham, size, TrangThai)
          VALUES (@MaChiNhanh, @MaSanPham, @size, @TrangThai);
        END
      `);

    return NextResponse.json({
      ok: true,
      data: { MaChiNhanh: maChiNhanh, MaSanPham: maSanPham, size, TrangThai: status },
      message: `Đã cập nhật trạng thái (${maSanPham} - ${size}) tại ${maChiNhanh}: ${
        status === 'ConMon' ? 'Đang bán' : 'Tạm hết'
      }.`,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
