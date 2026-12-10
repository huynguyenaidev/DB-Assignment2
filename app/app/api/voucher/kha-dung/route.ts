import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import { SQL_FUNC_LAY_VOUCHER_KHA_DUNG } from '@/app/lib/sqlQueries';

// Mục 2.4.b — Gọi hàm bảng dbo.fn_LayVoucherKhaDungChoDonHang (08_functions.sql)
export async function GET(request: NextRequest) {
  await connection();
  try {
    const { searchParams } = new URL(request.url);
    const maDonHang = searchParams.get('maDonHang');

    const pool = await getPool();
    const result = await pool
      .request()
      .input('MaDonHang', sql.VarChar(20), maDonHang ?? null)
      .query(SQL_FUNC_LAY_VOUCHER_KHA_DUNG);

    const rows = result.recordset.map((r) => ({
      ...r,
      GiaTriUuDai: Number(r.GiaTriUuDai ?? 0),
      SoTienGiamToiDa: Number(r.SoTienGiamToiDa ?? 0),
      DieuKienApDung: Number(r.DieuKienApDung ?? 0),
      CoTheApDung: Boolean(r.CoTheApDung),
      MucGiamDuKien: Number(r.MucGiamDuKien ?? 0),
    }));

    return NextResponse.json({
      ok: true,
      data: rows,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
