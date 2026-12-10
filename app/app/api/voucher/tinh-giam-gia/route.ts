import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import { SQL_FUNC_TINH_TONG_GIAM_GIA } from '@/app/lib/sqlQueries';

async function computeDiscount(
  maKH: string | null,
  tongTien: number,
  danhSachVoucher: string | null
) {
  const pool = await getPool();

  const [giamHangRes, tongGiamRes] = await Promise.all([
    pool
      .request()
      .input('MaKH', sql.VarChar(20), maKH)
      .input('TongTien', sql.Decimal(18, 2), tongTien)
      .input('DanhSachVoucher', sql.NVarChar(sql.MAX), null)
      .query(SQL_FUNC_TINH_TONG_GIAM_GIA),
    pool
      .request()
      .input('MaKH', sql.VarChar(20), maKH)
      .input('TongTien', sql.Decimal(18, 2), tongTien)
      .input('DanhSachVoucher', sql.NVarChar(sql.MAX), danhSachVoucher)
      .query(SQL_FUNC_TINH_TONG_GIAM_GIA),
  ]);

  const giamHang = Number(giamHangRes.recordset[0]?.TongTienGiam ?? 0);
  const tongGiam = Number(tongGiamRes.recordset[0]?.TongTienGiam ?? 0);
  const giamVoucher = Math.max(0, tongGiam - giamHang);
  const thanhToan = Math.max(0, tongTien - tongGiam);

  return NextResponse.json({
    ok: true,
    data: {
      MaKH: maKH,
      TongTien: tongTien,
      DanhSachVoucher: danhSachVoucher,
      giamHang,
      giamVoucher,
      tongGiam,
      thanhToan,
    },
  });
}

// Mục 2.4.a — Gọi hàm vô hướng dbo.fn_TinhTongGiamGiaDonHang (08_functions.sql)
export async function GET(request: NextRequest) {
  await connection();
  try {
    const { searchParams } = new URL(request.url);
    const maKH = searchParams.get('maKH') || null;
    const tongTien = Number(searchParams.get('tongTien') ?? 0);
    const danhSachVoucher = searchParams.get('danhSachVoucher') || null;
    return await computeDiscount(maKH, tongTien, danhSachVoucher);
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const maKH = body.MaKH ? String(body.MaKH).trim() : null;
    const tongTien = Number(body.TongTien ?? 0);

    let danhSachVoucher: string | null = null;
    if (typeof body.DanhSachVoucher === 'string' && body.DanhSachVoucher.trim() !== '') {
      danhSachVoucher = body.DanhSachVoucher.trim();
    } else if (Array.isArray(body.selectedVouchers) && body.selectedVouchers.length > 0) {
      danhSachVoucher = body.selectedVouchers
        .map((v: { MaVoucher: string; ID: number }) => `${v.MaVoucher}:${v.ID}`)
        .join(',');
    }

    return await computeDiscount(maKH, tongTien, danhSachVoucher);
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
