import sql, { ConnectionPool, config as SqlConfig } from 'mssql';
import { NextResponse } from 'next/server';

const sqlConfig: SqlConfig = {
  server: process.env.DB_HOST ?? '127.0.0.1',
  port: Number(process.env.DB_PORT ?? 1435),
  user: process.env.DB_USER ?? 'sa',
  password: process.env.DB_PASSWORD ?? process.env.SA_PASSWORD ?? '',
  database: process.env.DB_NAME ?? 'AssignmentDB',
  options: {
    encrypt: false,
    trustServerCertificate: true,
    enableArithAbort: true,
  },
  pool: {
    max: 10,
    min: 0,
    idleTimeoutMillis: 30000,
  },
};

declare global {
  var __mssqlPoolPromise: Promise<ConnectionPool> | undefined;
}

export async function getPool(): Promise<ConnectionPool> {
  if (!globalThis.__mssqlPoolPromise) {
    globalThis.__mssqlPoolPromise = new sql.ConnectionPool(sqlConfig)
      .connect()
      .catch((err) => {
        globalThis.__mssqlPoolPromise = undefined;
        throw err;
      });
  }
  const pool = await globalThis.__mssqlPoolPromise;
  if (!pool.connected) {
    globalThis.__mssqlPoolPromise = undefined;
    return getPool();
  }
  return pool;
}

export interface ParsedSqlError {
  code: number | null;
  message: string;
  httpStatus: number;
}

export function extractSqlError(err: unknown): ParsedSqlError {
  const anyErr = err as {
    number?: number;
    message?: string;
    originalError?: {
      info?: {
        number?: number;
        message?: string;
      };
      message?: string;
    };
  };

  const code = anyErr?.originalError?.info?.number ?? anyErr?.number ?? null;
  const message =
    anyErr?.originalError?.info?.message ??
    anyErr?.originalError?.message ??
    anyErr?.message ??
    'Lỗi cơ sở dữ liệu không xác định.';

  // Mã lỗi nghiệp vụ từ THROW 50001..50099 hoặc vi phạm ràng buộc SQL (547 CHECK/FK, 2627/2601 PK/UQ)
  if (code !== null && (code >= 50000 || code === 547)) {
    return { code, message, httpStatus: 400 };
  }
  if (code === 2627 || code === 2601) {
    return { code, message, httpStatus: 409 };
  }
  return { code, message, httpStatus: 500 };
}

export function sqlErrorResponse(err: unknown) {
  const parsed = extractSqlError(err);
  return NextResponse.json(
    {
      ok: false,
      errorNumber: parsed.code,
      message: parsed.message,
    },
    { status: parsed.httpStatus }
  );
}

export { sql };
