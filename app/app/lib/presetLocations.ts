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
