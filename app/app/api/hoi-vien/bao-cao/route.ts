import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import { SQL_EXEC_BAO_CAO_HOAT_DONG_HOI_VIEN } from '@/app/lib/sqlQueries';

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

function normalizeDateParam(val: string | null): { ok: true; value: string | null } | { ok: false } {
  if (val === null || val === undefined) return { ok: true, value: null };
  const s = String(val).trim();
  if (!s) return { ok: true, value: null };
  if (!DATE_RE.test(s)) return { ok: false };
  return { ok: true, value: s };
}

async function runBaoCao(maKH: string | null, tuNgay: string | null, denNgay: string | null) {
  const normTu = normalizeDateParam(tuNgay);
  const normDen = normalizeDateParam(denNgay);
  if (!normTu.ok || !normDen.ok) {
    return NextResponse.json(
      { ok: false, message: 'Định dạng ngày không hợp lệ (yêu cầu YYYY-MM-DD).' },
      { status: 400 }
    );
  }

  const pool = await getPool();
  const result = await pool
    .request()
    .input('MaKH', sql.VarChar(20), maKH && maKH.trim() ? maKH.trim() : null)
    .input('TuNgay', sql.Date, normTu.value)
    .input('DenNgay', sql.Date, normDen.value)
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
