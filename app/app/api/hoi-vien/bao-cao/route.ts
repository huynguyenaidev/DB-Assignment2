import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import { SQL_EXEC_BAO_CAO_HOAT_DONG_HOI_VIEN } from '@/app/lib/sqlQueries';

async function runBaoCao(maKH: string | null, tuNgay: string | null, denNgay: string | null) {
  const pool = await getPool();
  const result = await pool
    .request()
    .input('MaKH', sql.VarChar(20), maKH)
    .input('TuNgay', sql.Date, tuNgay)
    .input('DenNgay', sql.Date, denNgay)
    .query(SQL_EXEC_BAO_CAO_HOAT_DONG_HOI_VIEN);

  const recordsets = Array.isArray(result.recordsets) ? result.recordsets : [];
  const tongHopKy = recordsets[0]?.[0] ?? null;
  const chiTietDon = recordsets[1] ?? [];

  return NextResponse.json({
    ok: true,
    data: {
      tongHopKy,
      chiTietDon,
    },
  });
}

// Mục 2.3.b — Gọi thủ tục dbo.sp_BaoCaoHoatDongHoiVien (07_procedures.sql)
export async function GET(request: NextRequest) {
  await connection();
  try {
    const { searchParams } = new URL(request.url);
    const maKH = searchParams.get('maKH');
    const tuNgay = searchParams.get('tuNgay');
    const denNgay = searchParams.get('denNgay');
    return await runBaoCao(maKH, tuNgay, denNgay);
  } catch (err) {
    return sqlErrorResponse(err);
  }
}

export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    return await runBaoCao(body.MaKH ?? null, body.TuNgay ?? null, body.DenNgay ?? null);
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
