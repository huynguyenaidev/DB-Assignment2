import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import {
  SQL_INDEX_1_VI_VOUCHER,
  SQL_QUERY_2_VOUCHER_KHA_DUNG_VI,
  SQL_QUERY_5_HANG_HOI_VIEN,
} from '@/app/lib/sqlQueries';

export async function GET(request: NextRequest) {
  await connection();
  try {
    const pool = await getPool();
    const { searchParams } = new URL(request.url);
    const maKH = searchParams.get('maKH')?.trim();

    // Tận dụng trực tiếp Câu truy vấn 5 (04_queries.sql): hạng hiện tại & mốc lên hạng kế tiếp
    const hoiVienRes = await pool.request().query(SQL_QUERY_5_HANG_HOI_VIEN);

    if (!maKH) {
      return NextResponse.json({
        ok: true,
        data: hoiVienRes.recordset,
      });
    }

    // Khi truyền maKH: chạy thêm Câu truy vấn 2 (04_queries.sql) và truy vấn Chỉ mục 1 (test_1_2.sql)
    const [voucherKhaDungRes, viVoucherIdxRes, voucherCatalogRes] = await Promise.all([
      pool
        .request()
        .input('MaKH', sql.VarChar(20), maKH)
        .query(SQL_QUERY_2_VOUCHER_KHA_DUNG_VI),
      pool
        .request()
        .input('MaKH', sql.VarChar(20), maKH)
        .query(SQL_INDEX_1_VI_VOUCHER),
      pool.request().query(`
        SELECT
          MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai,
          CAST(GiaTriUuDai AS FLOAT) AS GiaTriUuDai,
          SoDiemCanDoi, TongSoLuongPhatHanh,
          CAST(SoTienGiamToiDa AS FLOAT) AS SoTienGiamToiDa,
          CAST(DieuKienApDung AS FLOAT) AS DieuKienApDung,
          MaKM
        FROM dbo.Voucher
        ORDER BY SoDiemCanDoi ASC, MaVoucher ASC;
      `),
    ]);

    return NextResponse.json({
      ok: true,
      data: hoiVienRes.recordset,
      voucherKhaDung: voucherKhaDungRes.recordset,
      viVoucherIndex: viVoucherIdxRes.recordset,
      vouchers: voucherCatalogRes.recordset,
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
