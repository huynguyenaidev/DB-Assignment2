import { NextRequest, NextResponse } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import { SQL_EXEC_DOI_DIEM_LAY_VOUCHER } from '@/app/lib/sqlQueries';

// Mục 2.3.a — Gọi thủ tục dbo.sp_DoiDiemLayVoucher (07_procedures.sql)
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const pool = await getPool();

    const result = await pool
      .request()
      .input('MaKH', sql.VarChar(20), body.MaKH ?? null)
      .input('MaVoucher', sql.VarChar(30), body.MaVoucher ?? null)
      .input('SoLuongDoi', sql.Int, body.SoLuongDoi !== undefined ? Number(body.SoLuongDoi) : 1)
      .input(
        'SoNgayHieuLuc',
        sql.Int,
        body.SoNgayHieuLuc !== undefined ? Number(body.SoNgayHieuLuc) : 30
      )
      .query(SQL_EXEC_DOI_DIEM_LAY_VOUCHER);

    const recordsets = Array.isArray(result.recordsets) ? result.recordsets : [];
    const hoiVien = recordsets[0]?.[0] ?? null;
    const voucherMoiCap = recordsets[1] ?? [];

    return NextResponse.json({
      ok: true,
      data: {
        hoiVien,
        voucherMoiCap,
      },
      message: `Đổi thành công ${voucherMoiCap.length} voucher ${body.MaVoucher} (-${hoiVien?.SoDiemDaTru ?? 0} điểm thưởng).`,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
