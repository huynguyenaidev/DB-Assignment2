import { NextRequest, NextResponse, connection } from 'next/server';
import { queryMockNearbyBranches } from '@/app/lib/mockSpatialBranches';

/**
 * Cờ chuyển đổi Mock <-> SQL Server thật.
 * Khi nhóm Database hoàn thành cột ChiNhanh.ViTri (GEOGRAPHY, SRID 4326),
 * Spatial Index SIX_ChiNhanh_ViTri và Stored Procedure dbo.sp_TimChiNhanhGanNhat,
 * chỉ cần đổi cờ này sang false và bật khối truy vấn SQL bên dưới.
 */
const USE_MOCK_SPATIAL = true;

export async function GET(req: NextRequest) {
  await connection();

  const { searchParams } = new URL(req.url);
  const rawLat = searchParams.get('lat');
  const rawLng = searchParams.get('lng');
  const rawRadiusKm = searchParams.get('radiusKm') ?? '5';
  const rawMaSanPham = searchParams.get('maSanPham')?.trim() || null;
  const rawSize = searchParams.get('size')?.trim() || null;
  const rawOnlyOpen = searchParams.get('onlyOpen') ?? '1';

  const lat = rawLat !== null ? Number(rawLat) : NaN;
  const lng = rawLng !== null ? Number(rawLng) : NaN;
  const radiusKm = Number(rawRadiusKm);
  const onlyOpen = rawOnlyOpen !== '0' && rawOnlyOpen.toLowerCase() !== 'false';

  if (!Number.isFinite(lat) || lat < -90 || lat > 90) {
    return NextResponse.json(
      { ok: false, message: 'Vĩ độ (lat) không hợp lệ. Giá trị phải nằm trong khoảng [-90, 90].' },
      { status: 400 }
    );
  }

  if (!Number.isFinite(lng) || lng < -180 || lng > 180) {
    return NextResponse.json(
      {
        ok: false,
        message: 'Kinh độ (lng) không hợp lệ. Giá trị phải nằm trong khoảng [-180, 180].',
      },
      { status: 400 }
    );
  }

  if (!Number.isFinite(radiusKm) || radiusKm <= 0 || radiusKm > 30) {
    return NextResponse.json(
      { ok: false, message: 'Bán kính tìm kiếm (radiusKm) phải lớn hơn 0 và tối đa 30 km.' },
      { status: 400 }
    );
  }

  if (rawMaSanPham && !rawSize) {
    return NextResponse.json(
      { ok: false, message: 'Thiếu tham số kích cỡ (size) khi lọc theo sản phẩm.' },
      { status: 400 }
    );
  }

  if (USE_MOCK_SPATIAL) {
    const data = queryMockNearbyBranches({
      lat,
      lng,
      radiusKm,
      maSanPham: rawMaSanPham,
      size: rawSize,
      onlyOpen,
    });

    return NextResponse.json({
      ok: true,
      data,
    });
  }

  /*
   * Khối tích hợp SQL Server thật (mở khi bạn làm DB hoàn thiện sp_TimChiNhanhGanNhat):
   *
   * import sql from 'mssql';
   * import { getPool, sqlErrorResponse } from '@/app/lib/db';
   *
   * try {
   *   const startedAt = performance.now();
   *   const pool = await getPool();
   *   const result = await pool
   *     .request()
   *     .input('ViDo', sql.Float, lat)
   *     .input('KinhDo', sql.Float, lng)
   *     .input('BanKinhMet', sql.Float, radiusKm * 1000)
   *     .input('MaSanPham', sql.VarChar(20), rawMaSanPham)
   *     .input('Size', sql.VarChar(20), rawSize)
   *     .input('ChiDangMoBan', sql.Bit, onlyOpen ? 1 : 0)
   *     .execute('dbo.sp_TimChiNhanhGanNhat');
   *
   *   const elapsedMs = Math.max(1, Math.round((performance.now() - startedAt) * 100) / 100);
   *   const branches = result.recordset;
   *   return NextResponse.json({
   *     ok: true,
   *     data: {
   *       branches,
   *       excluded: [],
   *       meta: {
   *         mode: 'sql',
   *         elapsedMs,
   *         sql: `EXEC dbo.sp_TimChiNhanhGanNhat @ViDo=${lat.toFixed(6)}, @KinhDo=${lng.toFixed(6)}, @BanKinhMet=${Math.round(radiusKm * 1000)}, @MaSanPham=${rawMaSanPham ? `'${rawMaSanPham}'` : 'NULL'}, @Size=${rawSize ? `'${rawSize}'` : 'NULL'}, @ChiDangMoBan=${onlyOpen ? 1 : 0}`,
   *         totalMatched: branches.length,
   *       },
   *     },
   *   });
   * } catch (err) {
   *   return sqlErrorResponse(err);
   * }
   */

  return NextResponse.json(
    { ok: false, message: 'Chưa bật chế độ kết nối SQL Server cho API Spatial.' },
    { status: 501 }
  );
}
