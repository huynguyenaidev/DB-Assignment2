import { NextResponse, connection } from 'next/server';
import { getPool, sqlErrorResponse } from '@/app/lib/db';

export async function GET() {
  await connection();
  try {
    const pool = await getPool();
    const result = await pool.request().query(`
      SELECT
        DB_NAME() AS DatabaseName,
        GETDATE() AS ServerTime,
        (SELECT COUNT(*) FROM sys.tables) AS TableCount,
        (SELECT COUNT(*) FROM sys.procedures WHERE name LIKE 'sp[_]%') AS ProcedureCount,
        (SELECT COUNT(*) FROM sys.triggers WHERE name LIKE 'trg[_]%') AS TriggerCount,
        (SELECT COUNT(*) FROM sys.objects WHERE type IN ('FN', 'TF') AND name LIKE 'fn[_]%') AS FunctionCount;
    `);
    return NextResponse.json({ ok: true, data: result.recordset[0] });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
