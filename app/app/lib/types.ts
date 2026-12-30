export type LoaiSanPham = 'DoUong' | 'DoAn' | 'Topping' | 'Combo';

export interface DanhMuc {
  MaDanhMuc: string;
  TenDanhMuc: string;
  MoTa: string;
}

export interface SanPham {
  MaSanPham: string;
  size: string; // 'S' | 'M' | 'L' | 'Standard'
  TenSanPham: string;
  MoTa: string;
  GiaGiamThem: number;
  Nhan: string;
  MaDanhMuc: string;
  // Thuộc tính mở rộng phục vụ hiển thị từ LichSuGia, bảng con & HinhAnh_SanPham
  MucGiaApDung: number;
  LoaiSP: LoaiSanPham;
  DungTich?: number | null;
  DinhLuong?: number | null;
  NgayNhap?: string | null;
  HanSuDung?: string | null;
  CachBaoQuan?: string | null;
  TrongLuong?: number | null;
  HinhAnh?: string | null;
}

export interface ComboBaoGomSP {
  MaCombo: string;
  sizeCombo: string;
  MaSanPham: string;
  sizeSanPham: string;
  SoLuong: number;
}

export interface SanPhamTopping {
  MaSanPham: string;
  size: string;
  MaTopping: string;
  SizeTopping: string;
}

export interface ChiNhanh {
  MaChiNhanh: string;
  TenChiNhanh: string;
  DiaChi: string;
  TrangThai: 'DangMoBan' | 'TamNgung' | 'DongCua';
  GioMoCua: string;
  GioDongCua: string;
  KinhDo?: number | null;
  ViDo?: number | null;
}

export interface ChiNhanhBaoGomSP {
  MaChiNhanh: string;
  MaSanPham: string;
  size: string;
  TrangThai: 'ConMon' | 'TamHet';
}

export interface HangHoiVien {
  MaHang: string;
  TenHang: string;
  DiemTichLuyToiThieu: number;
  TiLeChietKhau: number; // % giảm thêm cho hạng
}

export interface KhachHang {
  MaKH: string;
  Ho: string;
  Ten: string;
  Email: string;
  DiemThuong: number;
  DiemTichLuy: number;
}

export interface ThuocHang {
  MaKH: string;
  MaHang: string;
  ThoiDiemLenHang: string;
}

export interface DonHang {
  MaDonHang: string;
  ThoiGianDat: string;
  KenhDatHang: 'TaiQuay' | 'UngDung';
  PTThanhToan: 'TienMat' | 'ChuyenKhoan' | 'ViDienTu';
  TrangThaiDon: 'DangChon' | 'TiepNhan' | 'DangPhaChe' | 'HoanThanh';
  TrangThaiThanhToan: 'ChuaThanhToan' | 'DaThanhToan';
  DiaChiNhan: string | null; // null = Nhận tại quán
  MaKH: string | null;
  MaNV: string | null;
  MaChiNhanh: string;
  TongTien: number; // Cột dẫn xuất cập nhật bởi Trigger 2.2
  DiemThuongNhanDuoc: number;
  DiemTichLuyNhanDuoc: number;
}

export interface DongDonHang {
  MaDonHang: string;
  STTDong: number;
  SoLuong: number;
  DonGia: number;
  GhiChu: string;
  MaSanPham: string;
  size: string;
}

export interface Voucher {
  MaVoucher: string;
  TenVoucher: string;
  LoaiVoucher: 'ChienDich' | 'PhoThong';
  LoaiUuDai: 'PhanTram' | 'TienCoDinh';
  GiaTriUuDai: number;
  SoDiemCanDoi: number;
  TongSoLuongPhatHanh: number;
  SoTienGiamToiDa: number;
  DieuKienApDung: number; // Giá trị đơn tối thiểu
  MaKM: string | null;
}

export interface VoucherCaNhan {
  MaVoucher: string;
  ID: number;
  NgayNhan: string;
  HanSuDung: string;
  TrangThai: 'ChuaSuDung' | 'DaSuDung' | 'HetHan';
  MaNguoiSoHuu: string;
  MaDonHang: string | null;
  SoTienThucGiam: number;
}

// Kết quả Hàm 2.4.b: dbo.fn_LayVoucherKhaDungChoDonHang
export interface EligibleVoucher {
  MaVoucher: string;
  ID: number;
  TenVoucher: string;
  LoaiUuDai: 'PhanTram' | 'TienCoDinh';
  GiaTriUuDai: number;
  SoTienGiamToiDa: number;
  DieuKienApDung: number;
  HanSuDung: string;
  CoTheApDung: boolean;
  MucGiamDuKien: number;
  LyDoKhongHopLe: string | null;
}

// Kết quả Hàm 2.4.a: dbo.fn_TinhTongGiamGiaDonHang
export interface OrderDiscountResult {
  giamHang: number;
  giamVoucher: number;
  tongGiam: number;
  thanhToan: number;
}

// Kết quả Thủ tục 2.3.b: dbo.sp_BaoCaoHoatDongHoiVien
export interface BaoCaoTongHopKy {
  MaKH: string;
  HoTen: string;
  TuNgay: string;
  DenNgay: string;
  TongSoDonDaThanhToan: number;
  TongSoLuongMon: number;
  TongTienHang: number;
  TongTienGiamVoucher: number;
  TongTienThucTra: number;
  TongDiemTichLuyTrongKy: number;
  XepLoaiHoatDong: string;
}

export interface BaoCaoChiTietDon {
  MaDonHang: string;
  ThoiGianDat: string;
  TenChiNhanh: string;
  SoLuongMon: number;
  TongTienHang: number;
  TienGiamVoucher: number;
  TienThucTra: number;
  DiemNhanDuoc: number;
  PhanLoaiDon: string;
}

export interface BaoCaoHoatDongResult {
  tongHopKy: BaoCaoTongHopKy | null;
  chiTietDon: BaoCaoChiTietDon[];
}

// Kết quả Câu truy vấn 5 (04_queries.sql)
export interface MemberRankSummary {
  MaKH: string;
  HoTen: string;
  Email: string;
  DiemThuong: number;
  DiemTichLuy: number;
  HangHienTai: string;
  TiLeChietKhau: number;
  MocDiemHangKeTiep: number | null;
}

export interface SqlLogEntry {
  id: string;
  timestamp: string;
  type: 'SP_2_1' | 'TRIGGER_2_2' | 'SP_2_3' | 'FUNC_2_4' | 'SPATIAL_EXT';
  title: string;
  detail: string;
}

// Mở rộng Spatial Database & Bản đồ: dbo.sp_TimChiNhanhGanNhat
export interface NearbyBranch {
  MaChiNhanh: string;
  TenChiNhanh: string;
  DiaChi: string;
  TrangThai: 'DangMoBan' | 'TamNgung' | 'DongCua';
  GioMoCua: string;
  GioDongCua: string;
  KinhDo: number;
  ViDo: number;
  SDT: string | null;
  TrangThaiMon: 'ConMon' | 'TamHet' | 'KhongBan' | null;
  KhoangCachMet: number;
}

export interface ExcludedBranch extends NearbyBranch {
  LyDoLoai: 'TamNgung' | 'DongCua' | 'NgoaiGioMoCua' | 'TamHet' | 'KhongBan';
}

export interface NearbyBranchesQuery {
  lat: number;
  lng: number;
  radiusKm: number;
  maSanPham?: string | null;
  size?: string | null;
  onlyOpen?: boolean;
  onlyOpenNow?: boolean;
  showExcluded?: boolean;
}

export interface NearbyBranchesResponse {
  branches: NearbyBranch[];
  excluded: ExcludedBranch[];
  meta: {
    mode: 'mock' | 'sql';
    elapsedMs: number;
    sql: string;
    totalMatched: number;
    totalExcluded: number;
  };
}
