import { NextRequest, NextResponse, connection } from 'next/server';
import { getPool, sql, sqlErrorResponse } from '@/app/lib/db';
import { queryMockNearbyBranches } from '@/app/lib/mockSpatialBranches';
import { ExcludedBranch, NearbyBranch } from '@/app/lib/types';

/**
 * Cờ chuyển đổi Mock <-> SQL Server thật.
 * Mặc định false để gọi trực tiếp dbo.sp_TimChiNhanhGanNhat (yêu cầu đã chạy
 * database/sql/demo_nearest_shop/01..04). Đổi sang true nếu muốn demo thuần mock.
 */
const USE_MOCK_SPATIAL = false;

interface SpatialBranchRow extends NearbyBranch {
  LyDoLoai: ExcludedBranch['LyDoLoai'] | null;
}

export async function GET(req: NextRequest) {
  await connection();

  const { searchParams } = new URL(req.url);
  const rawLat = searchParams.get('lat');
  const rawLng = searchParams.get('lng');
  const rawRadiusKm = searchParams.get('radiusKm') ?? '5';
  const rawMaSanPham = searchParams.get('maSanPham')?.trim() || null;
  const rawSize = searchParams.get('size')?.trim() || null;
  const rawOnlyOpen = searchParams.get('onlyOpen') ?? '1';
  const rawOnlyOpenNow = searchParams.get('onlyOpenNow') ?? '0';
  const rawShowExcluded = searchParams.get('showExcluded') ?? '0';

  const lat = rawLat !== null ? Number(rawLat) : NaN;
  const lng = rawLng !== null ? Number(rawLng) : NaN;
  const radiusKm = Number(rawRadiusKm);
  const onlyOpen = rawOnlyOpen !== '0' && rawOnlyOpen.toLowerCase() !== 'false';
  const onlyOpenNow = rawOnlyOpenNow === '1' || rawOnlyOpenNow.toLowerCase() === 'true';
  const showExcluded = rawShowExcluded === '1' || rawShowExcluded.toLowerCase() === 'true';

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

  if ((rawMaSanPham === null) !== (rawSize === null)) {
    return NextResponse.json(
      {
        ok: false,
        message: rawMaSanPham
          ? 'Thiếu tham số kích cỡ (size) khi lọc theo sản phẩm.'
          : 'Cần có mã sản phẩm (maSanPham) khi truyền kích cỡ (size).',
      },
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
      showExcluded,
    });

    return NextResponse.json({
      ok: true,
      data,
    });
  }

  try {
    const startedAt = performance.now();
    const pool = await getPool();
    const result = await pool
      .request()
      .input('ViDo', sql.Float, lat)
      .input('KinhDo', sql.Float, lng)
      .input('BanKinhMet', sql.Float, radiusKm * 1000)
      .input('MaSanPham', sql.VarChar(20), rawMaSanPham)
      .input('Size', sql.VarChar(20), rawSize)
      .input('ChiDangMoBan', sql.Bit, onlyOpen ? 1 : 0)
      .input('HienChiNhanhBiLoai', sql.Bit, showExcluded ? 1 : 0)
      .input('ChiDangMoCua', sql.Bit, onlyOpenNow ? 1 : 0)
      .output('SoChiNhanhBiLoai', sql.Int)
      .execute('dbo.sp_TimChiNhanhGanNhat');

    const elapsedMs = Math.max(1, Math.round((performance.now() - startedAt) * 100) / 100);
    const rows = result.recordset as SpatialBranchRow[];
    const branches: NearbyBranch[] = [];
    const excluded: ExcludedBranch[] = [];

    for (const row of rows) {
      const { LyDoLoai, ...branch } = row;
      if (LyDoLoai === null) {
        branches.push(branch);
      } else {
        excluded.push({ ...branch, LyDoLoai });
      }
    }

    const totalExcluded = Number(result.output?.SoChiNhanhBiLoai ?? excluded.length);

    return NextResponse.json({
      ok: true,
      data: {
        branches,
        excluded,
        meta: {
          mode: 'sql',
          elapsedMs,
          sql: `EXEC dbo.sp_TimChiNhanhGanNhat @ViDo=${lat.toFixed(6)}, @KinhDo=${lng.toFixed(6)}, @BanKinhMet=${Math.round(radiusKm * 1000)}, @MaSanPham=${rawMaSanPham ? `'${rawMaSanPham}'` : 'NULL'}, @Size=${rawSize ? `'${rawSize}'` : 'NULL'}, @ChiDangMoBan=${onlyOpen ? 1 : 0}, @HienChiNhanhBiLoai=${showExcluded ? 1 : 0}, @ChiDangMoCua=${onlyOpenNow ? 1 : 0}, @SoChiNhanhBiLoai=@SoChiNhanhBiLoai OUTPUT`,
          totalMatched: branches.length,
          totalExcluded,
        },
      },
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
