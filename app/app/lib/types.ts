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
  // Thuộc tính mở rộng phục vụ hiển thị từ LichSuGia & bảng con
  MucGiaApDung: number;
  LoaiSP: LoaiSanPham;
}

export interface ChiNhanh {
  MaChiNhanh: string;
  TenChiNhanh: string;
  DiaChi: string;
  TrangThai: 'DangMoBan' | 'TamNgung' | 'DongCua';
  GioMoCua: string;
  GioDongCua: string;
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

export interface SqlLogEntry {
  id: string;
  timestamp: string;
  type: 'SP_2_1' | 'TRIGGER_2_2' | 'SP_2_3' | 'FUNC_2_4';
  title: string;
  detail: string;
}
