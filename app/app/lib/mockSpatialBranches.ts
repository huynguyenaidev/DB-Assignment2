import {
  ExcludedBranch,
  NearbyBranch,
  NearbyBranchesQuery,
  NearbyBranchesResponse,
} from './types';

export interface PresetLocation {
  id: string;
  label: string;
  shortLabel: string;
  lat: number;
  lng: number;
}

export const PRESET_LOCATIONS: PresetLocation[] = [
  {
    id: 'bk-q10',
    label: 'ĐH Bách Khoa — Cổng Tô Hiến Thành (Q.10)',
    shortLabel: 'ĐH Bách Khoa',
    lat: 10.77412,
    lng: 106.65965,
  },
  {
    id: 'nguyen-hue',
    label: 'Công viên Bến Bạch Đằng (Q.1)',
    shortLabel: 'Nguyễn Huệ',
    lat: 10.77285,
    lng: 106.70612,
  },
  {
    id: 'lang-dh',
    label: 'KTX Khu A ĐHQG (Thủ Đức)',
    shortLabel: 'Làng ĐH',
    lat: 10.87815,
    lng: 106.80512,
  },
  {
    id: 'phu-nhuan',
    label: 'Ngã tư Phú Nhuận (Phú Nhuận)',
    shortLabel: 'Phú Nhuận',
    lat: 10.79912,
    lng: 106.68545,
  },
  {
    id: 'hang-xanh',
    label: 'Ngã tư Hàng Xanh (Bình Thạnh)',
    shortLabel: 'Hàng Xanh',
    lat: 10.8031,
    lng: 106.7102,
  },
];

export interface MockSpatialBranch {
  MaChiNhanh: string;
  TenChiNhanh: string;
  DiaChi: string;
  TrangThai: 'DangMoBan' | 'TamNgung' | 'DongCua';
  GioMoCua: string;
  GioDongCua: string;
  KinhDo: number;
  ViDo: number;
  SDT: string | null;
  /** Map khóa `${MaSanPham}__${size}` -> 'ConMon' | 'TamHet' */
  menu: Record<string, 'ConMon' | 'TamHet'>;
}

/**
 * Dữ liệu mock phục vụ phát triển Frontend trước khi nối dbo.sp_TimChiNhanhGanNhat.
 * - CN01..CN04 khớp chính xác dữ liệu thật trong database/sql/02_seed_data.sql.
 * - CN05..CN08 là chi nhánh TP.HCM mẫu bổ sung để minh họa trực quan trên bản đồ.
 */
export const MOCK_SPATIAL_BRANCHES: MockSpatialBranch[] = [
  {
    MaChiNhanh: 'CN01',
    TenChiNhanh: 'CN Lý Thường Kiệt (Q.10)',
    DiaChi: '268 Lý Thường Kiệt, P.14, Q.10, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '07:00',
    GioDongCua: '22:30',
    KinhDo: 106.657891,
    ViDo: 10.772109,
    SDT: '02838651111',
    menu: {
      SP01__S: 'ConMon',
      SP01__M: 'ConMon',
      SP01__L: 'ConMon',
      SP02__M: 'ConMon',
      SP03__M: 'TamHet',
      SP04__Standard: 'ConMon',
      SP05__Standard: 'ConMon',
      CB01__Standard: 'ConMon',
      CB02__Standard: 'ConMon',
    },
  },
  {
    MaChiNhanh: 'CN02',
    TenChiNhanh: 'CN Nguyễn Huệ (Q.1)',
    DiaChi: '42 Nguyễn Huệ, Bến Nghé, Q.1, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '07:00',
    GioDongCua: '23:00',
    KinhDo: 106.703712,
    ViDo: 10.774518,
    SDT: '02838222222',
    menu: {
      SP01__M: 'ConMon',
      SP01__L: 'TamHet',
      SP02__M: 'ConMon',
      SP03__M: 'ConMon',
      SP04__Standard: 'ConMon',
    },
  },
  {
    MaChiNhanh: 'CN03',
    TenChiNhanh: 'CN Làng Đại Học (Thủ Đức)',
    DiaChi: 'Đông Hòa, Dĩ An / TP. Thủ Đức',
    TrangThai: 'DangMoBan',
    GioMoCua: '06:30',
    GioDongCua: '22:00',
    KinhDo: 106.80245,
    ViDo: 10.87562,
    SDT: '02837243333',
    menu: {
      SP01__M: 'ConMon',
      SP01__L: 'ConMon',
      CB01__Standard: 'ConMon',
    },
  },
  {
    MaChiNhanh: 'CN04',
    TenChiNhanh: 'CN Phú Nhuận (Q. Phú Nhuận)',
    DiaChi: '118 Phan Xích Long, P.2, Q. Phú Nhuận, TP.HCM',
    TrangThai: 'TamNgung',
    GioMoCua: '07:30',
    GioDongCua: '22:00',
    KinhDo: 106.68892,
    ViDo: 10.79951,
    SDT: '02835174444',
    menu: {
      SP01__S: 'ConMon',
      SP01__M: 'ConMon',
      SP04__Standard: 'ConMon',
    },
  },
  {
    MaChiNhanh: 'CN05',
    TenChiNhanh: 'CN Võ Văn Tần (Q.3)',
    DiaChi: '185 Võ Văn Tần, P.5, Q.3, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '07:00',
    GioDongCua: '22:30',
    KinhDo: 106.68692,
    ViDo: 10.77685,
    SDT: '02839305555',
    menu: {
      SP01__S: 'ConMon',
      SP01__M: 'ConMon',
      SP01__L: 'ConMon',
      SP02__M: 'ConMon',
      SP03__M: 'ConMon',
      SP04__Standard: 'ConMon',
      SP07__Standard: 'ConMon',
      SP08__M: 'ConMon',
      CB03__Standard: 'ConMon',
    },
  },
  {
    MaChiNhanh: 'CN06',
    TenChiNhanh: 'CN An Dương Vương (Q.5)',
    DiaChi: '227 An Dương Vương, P.4, Q.5, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '06:30',
    GioDongCua: '22:00',
    KinhDo: 106.67821,
    ViDo: 10.75948,
    SDT: '02838356666',
    menu: {
      SP01__S: 'ConMon',
      SP01__M: 'ConMon',
      SP01__L: 'ConMon',
      SP02__M: 'TamHet',
      SP05__Standard: 'ConMon',
      SP06__Standard: 'ConMon',
      CB01__Standard: 'ConMon',
    },
  },
  {
    MaChiNhanh: 'CN07',
    TenChiNhanh: 'CN Điện Biên Phủ (Bình Thạnh)',
    DiaChi: '520 Điện Biên Phủ, P.21, Q. Bình Thạnh, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '07:00',
    GioDongCua: '23:00',
    KinhDo: 106.71195,
    ViDo: 10.80168,
    SDT: '02835127777',
    menu: {
      SP01__M: 'ConMon',
      SP01__L: 'ConMon',
      SP02__M: 'ConMon',
      SP03__M: 'ConMon',
      SP04__Standard: 'TamHet',
      SP07__Standard: 'ConMon',
      SP08__M: 'ConMon',
      CB02__Standard: 'ConMon',
    },
  },
  {
    MaChiNhanh: 'CN08',
    TenChiNhanh: 'CN Nguyễn Thị Thập (Q.7)',
    DiaChi: '312 Nguyễn Thị Thập, Tân Quy, Q.7, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '07:00',
    GioDongCua: '22:30',
    KinhDo: 106.70884,
    ViDo: 10.73852,
    SDT: '02837718888',
    menu: {
      SP01__S: 'ConMon',
      SP01__M: 'ConMon',
      SP02__M: 'ConMon',
      SP03__M: 'ConMon',
      SP04__Standard: 'ConMon',
      SP08__M: 'ConMon',
      CB01__Standard: 'ConMon',
      CB03__Standard: 'ConMon',
    },
  },
];

export interface MockFallbackProduct {
  MaSanPham: string;
  size: string;
  TenSanPham: string;
  MaDanhMuc: string;
  TenDanhMuc: string;
}

/**
 * Fallback danh sách sản phẩm khớp 02_seed_data.sql — CHỈ dùng khi
 * DbContext.sanPhams rỗng (ví dụ chạy Frontend bằng `npm run dev` chưa bật SQL Server).
 */
export const MOCK_FALLBACK_PRODUCTS: MockFallbackProduct[] = [
  { MaSanPham: 'SP01', size: 'S', TenSanPham: 'Cà Phê Sữa Đá', MaDanhMuc: 'DM01', TenDanhMuc: 'Cà Phê' },
  { MaSanPham: 'SP01', size: 'M', TenSanPham: 'Cà Phê Sữa Đá', MaDanhMuc: 'DM01', TenDanhMuc: 'Cà Phê' },
  { MaSanPham: 'SP01', size: 'L', TenSanPham: 'Cà Phê Sữa Đá', MaDanhMuc: 'DM01', TenDanhMuc: 'Cà Phê' },
  { MaSanPham: 'SP02', size: 'M', TenSanPham: 'Trà Đào Cam Sả', MaDanhMuc: 'DM02', TenDanhMuc: 'Trà Trái Cây' },
  { MaSanPham: 'SP08', size: 'M', TenSanPham: 'Trà Sen Vàng', MaDanhMuc: 'DM02', TenDanhMuc: 'Trà Trái Cây' },
  { MaSanPham: 'SP03', size: 'M', TenSanPham: 'Matcha Latte Kem Sữa', MaDanhMuc: 'DM03', TenDanhMuc: 'Matcha & Đá Xay' },
  { MaSanPham: 'SP04', size: 'Standard', TenSanPham: 'Bánh Tiramisu', MaDanhMuc: 'DM04', TenDanhMuc: 'Bánh Ngọt' },
  { MaSanPham: 'SP07', size: 'Standard', TenSanPham: 'Bánh Croissant Bơ', MaDanhMuc: 'DM04', TenDanhMuc: 'Bánh Ngọt' },
  { MaSanPham: 'SP05', size: 'Standard', TenSanPham: 'Trân Châu Trắng', MaDanhMuc: 'DM05', TenDanhMuc: 'Topping' },
  { MaSanPham: 'SP06', size: 'Standard', TenSanPham: 'Sốt Kem Trứng', MaDanhMuc: 'DM05', TenDanhMuc: 'Topping' },
  { MaSanPham: 'CB01', size: 'Standard', TenSanPham: 'Combo Sáng Tỉnh Táo', MaDanhMuc: 'DM06', TenDanhMuc: 'Combo Tiết Kiệm' },
  { MaSanPham: 'CB02', size: 'Standard', TenSanPham: 'Combo Đôi Bạn Thân', MaDanhMuc: 'DM06', TenDanhMuc: 'Combo Tiết Kiệm' },
  { MaSanPham: 'CB03', size: 'Standard', TenSanPham: 'Combo Trà Chiều', MaDanhMuc: 'DM06', TenDanhMuc: 'Combo Tiết Kiệm' },
];

const EARTH_RADIUS_METERS = 6371008.8;

function toRadians(deg: number): number {
  return (deg * Math.PI) / 180;
}

/**
 * Tính khoảng cách mặt cầu (mét) giữa 2 tọa độ WGS84 để mô phỏng geography::STDistance trong lúc mock.
 */
export function haversineDistanceMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  const dLat = toRadians(lat2 - lat1);
  const dLng = toRadians(lng2 - lng1);
  const rLat1 = toRadians(lat1);
  const rLat2 = toRadians(lat2);

  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(rLat1) * Math.cos(rLat2) * Math.sin(dLng / 2) * Math.sin(dLng / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return EARTH_RADIUS_METERS * c;
}

function buildSqlPreview(
  lat: number,
  lng: number,
  radiusMeters: number,
  maSanPham: string | null,
  size: string | null,
  onlyOpen: boolean,
  showExcluded: boolean
): string {
  const spArg = maSanPham ? `'${maSanPham}'` : 'NULL';
  const sizeArg = size ? `'${size}'` : 'NULL';
  return `EXEC dbo.sp_TimChiNhanhGanNhat @ViDo=${lat.toFixed(6)}, @KinhDo=${lng.toFixed(6)}, @BanKinhMet=${Math.round(
    radiusMeters
  )}, @MaSanPham=${spArg}, @Size=${sizeArg}, @ChiDangMoBan=${onlyOpen ? 1 : 0}, @HienChiNhanhBiLoai=${
    showExcluded ? 1 : 0
  }, @SoChiNhanhBiLoai=@SoChiNhanhBiLoai OUTPUT`;
}

export function queryMockNearbyBranches(query: NearbyBranchesQuery): NearbyBranchesResponse {
  const startedAt = performance.now();
  const radiusMeters = query.radiusKm * 1000;
  const onlyOpen = query.onlyOpen ?? true;
  const showExcluded = query.showExcluded ?? false;
  const maSanPham = query.maSanPham?.trim() || null;
  const size = query.size?.trim() || null;
  const filterByProduct = Boolean(maSanPham && size);
  const productKey = filterByProduct ? `${maSanPham}__${size}` : null;

  const branches: NearbyBranch[] = [];
  const excluded: ExcludedBranch[] = [];

  for (const cn of MOCK_SPATIAL_BRANCHES) {
    const rawDistance = haversineDistanceMeters(query.lat, query.lng, cn.ViDo, cn.KinhDo);
    const KhoangCachMet = Math.round(rawDistance * 10) / 10;
    const TrangThaiMon: NearbyBranch['TrangThaiMon'] = productKey
      ? cn.menu[productKey] ?? 'KhongBan'
      : null;

    const baseBranch: NearbyBranch = {
      MaChiNhanh: cn.MaChiNhanh,
      TenChiNhanh: cn.TenChiNhanh,
      DiaChi: cn.DiaChi,
      TrangThai: cn.TrangThai,
      GioMoCua: cn.GioMoCua,
      GioDongCua: cn.GioDongCua,
      KinhDo: cn.KinhDo,
      ViDo: cn.ViDo,
      SDT: cn.SDT,
      TrangThaiMon,
      KhoangCachMet,
    };

    if (KhoangCachMet > radiusMeters) {
      continue;
    }

    // Ưu tiên phân loại lý do loại để hiển thị trực quan khi demo đối chiếu
    if (onlyOpen && cn.TrangThai !== 'DangMoBan') {
      excluded.push({ ...baseBranch, LyDoLoai: cn.TrangThai });
      continue;
    }

    if (filterByProduct && TrangThaiMon !== 'ConMon') {
      excluded.push({
        ...baseBranch,
        LyDoLoai: TrangThaiMon === 'TamHet' ? 'TamHet' : 'KhongBan',
      });
      continue;
    }

    branches.push(baseBranch);
  }

  const compareByDistanceThenId = (a: NearbyBranch, b: NearbyBranch) =>
    a.KhoangCachMet - b.KhoangCachMet || a.MaChiNhanh.localeCompare(b.MaChiNhanh);

  branches.sort(compareByDistanceThenId);
  excluded.sort(compareByDistanceThenId);

  const totalExcluded = excluded.length;
  const elapsedMs = Math.max(1, Math.round((performance.now() - startedAt) * 100) / 100);

  return {
    branches,
    excluded: showExcluded ? excluded : [],
    meta: {
      mode: 'mock',
      elapsedMs,
      sql: buildSqlPreview(
        query.lat,
        query.lng,
        radiusMeters,
        maSanPham,
        size,
        onlyOpen,
        showExcluded
      ),
      totalMatched: branches.length,
      totalExcluded,
    },
  };
}
