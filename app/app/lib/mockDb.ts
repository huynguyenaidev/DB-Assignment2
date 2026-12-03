import {
  ChiNhanh,
  ChiNhanhBaoGomSP,
  DanhMuc,
  DongDonHang,
  DonHang,
  HangHoiVien,
  KhachHang,
  SanPham,
  ThuocHang,
  Voucher,
  VoucherCaNhan,
} from './types';

export const INITIAL_DANH_MUC: DanhMuc[] = [
  { MaDanhMuc: 'DM01', TenDanhMuc: 'Cà Phê', MoTa: 'Cà phê phin truyền thống và Espresso' },
  { MaDanhMuc: 'DM02', TenDanhMuc: 'Trà Trái Cây', MoTa: 'Các dòng trà ủ lạnh kết hợp trái cây tươi' },
  { MaDanhMuc: 'DM03', TenDanhMuc: 'Matcha & Đá Xay', MoTa: 'Thức uống từ bột Matcha Nhật Bản' },
  { MaDanhMuc: 'DM04', TenDanhMuc: 'Bánh Ngọt', MoTa: 'Bánh mì, bánh kem ăn kèm' },
  { MaDanhMuc: 'DM05', TenDanhMuc: 'Topping', MoTa: 'Các loại topping ăn kèm hoặc mua riêng' },
  { MaDanhMuc: 'DM06', TenDanhMuc: 'Combo Tiết Kiệm', MoTa: 'Gói combo nước và bánh giá ưu đãi' },
];

export const INITIAL_SAN_PHAM: SanPham[] = [
  {
    MaSanPham: 'SP01',
    size: 'M',
    TenSanPham: 'Cà Phê Sữa Đá',
    MoTa: 'Cà phê phin đậm đà kết hợp sữa đặc truyền thống.',
    GiaGiamThem: 0,
    Nhan: 'Bán chạy',
    MaDanhMuc: 'DM01',
    MucGiaApDung: 35000,
    LoaiSP: 'DoUong',
  },
  {
    MaSanPham: 'SP01',
    size: 'L',
    TenSanPham: 'Cà Phê Sữa Đá',
    MoTa: 'Cà phê phin đậm đà kết hợp sữa đặc truyền thống (cỡ Lớn).',
    GiaGiamThem: 0,
    Nhan: 'Bán chạy',
    MaDanhMuc: 'DM01',
    MucGiaApDung: 45000,
    LoaiSP: 'DoUong',
  },
  {
    MaSanPham: 'SP02',
    size: 'M',
    TenSanPham: 'Trà Đào Cam Sả',
    MoTa: 'Trà đen ủ lạnh thanh mát cùng đào miếng và hương sả.',
    GiaGiamThem: 5000,
    Nhan: 'Mới',
    MaDanhMuc: 'DM02',
    MucGiaApDung: 49000,
    LoaiSP: 'DoUong',
  },
  {
    MaSanPham: 'SP03',
    size: 'M',
    TenSanPham: 'Matcha Latte Kem Sữa',
    MoTa: 'Bột matcha nguyên chất hòa quyện sữa tươi thanh trùng.',
    GiaGiamThem: 0,
    Nhan: 'Yêu thích',
    MaDanhMuc: 'DM03',
    MucGiaApDung: 55000,
    LoaiSP: 'DoUong',
  },
  {
    MaSanPham: 'SP04',
    size: 'Standard',
    TenSanPham: 'Bánh Tiramisu',
    MoTa: 'Bánh mềm vị cà phê cacao chuẩn Ý.',
    GiaGiamThem: 0,
    Nhan: 'Bánh ngọt',
    MaDanhMuc: 'DM04',
    MucGiaApDung: 39000,
    LoaiSP: 'DoAn',
  },
  {
    MaSanPham: 'SP05',
    size: 'Standard',
    TenSanPham: 'Trân Châu Trắng',
    MoTa: 'Topping giòn dai 30g.',
    GiaGiamThem: 0,
    Nhan: 'Topping',
    MaDanhMuc: 'DM05',
    MucGiaApDung: 10000,
    LoaiSP: 'Topping',
  },
  {
    MaSanPham: 'CB01',
    size: 'Standard',
    TenSanPham: 'Combo Sáng Tỉnh Táo',
    MoTa: '1 Cà Phê Sữa Đá (M) + 1 Bánh Tiramisu.',
    GiaGiamThem: 0,
    Nhan: 'Combo',
    MaDanhMuc: 'DM06',
    MucGiaApDung: 65000,
    LoaiSP: 'Combo',
  },
];

export const INITIAL_CHI_NHANH: ChiNhanh[] = [
  {
    MaChiNhanh: 'CN01',
    TenChiNhanh: 'CN Lý Thường Kiệt (Q.10)',
    DiaChi: '268 Lý Thường Kiệt, P.14, Q.10, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '07:00',
    GioDongCua: '22:30',
  },
  {
    MaChiNhanh: 'CN02',
    TenChiNhanh: 'CN Nguyễn Huệ (Q.1)',
    DiaChi: '42 Nguyễn Huệ, Bến Nghé, Q.1, TP.HCM',
    TrangThai: 'DangMoBan',
    GioMoCua: '07:00',
    GioDongCua: '23:00',
  },
  {
    MaChiNhanh: 'CN03',
    TenChiNhanh: 'CN Làng Đại Học (Thủ Đức)',
    DiaChi: 'Đông Hòa, Dĩ An / TP. Thủ Đức',
    TrangThai: 'DangMoBan',
    GioMoCua: '06:30',
    GioDongCua: '22:00',
  },
];

export const INITIAL_CN_SAN_PHAM: ChiNhanhBaoGomSP[] = [
  // CN01: Có đủ món, riêng Matcha Latte (SP03) tạm hết
  { MaChiNhanh: 'CN01', MaSanPham: 'SP01', size: 'M', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN01', MaSanPham: 'SP01', size: 'L', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN01', MaSanPham: 'SP02', size: 'M', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN01', MaSanPham: 'SP03', size: 'M', TrangThai: 'TamHet' },
  { MaChiNhanh: 'CN01', MaSanPham: 'SP04', size: 'Standard', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN01', MaSanPham: 'SP05', size: 'Standard', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN01', MaSanPham: 'CB01', size: 'Standard', TrangThai: 'ConMon' },
  // CN02: Có Cà Phê Sữa Đá (chỉ size M còn, size L tạm hết), Trà Đào, Matcha, Bánh Tiramisu
  { MaChiNhanh: 'CN02', MaSanPham: 'SP01', size: 'M', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN02', MaSanPham: 'SP01', size: 'L', TrangThai: 'TamHet' },
  { MaChiNhanh: 'CN02', MaSanPham: 'SP02', size: 'M', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN02', MaSanPham: 'SP03', size: 'M', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN02', MaSanPham: 'SP04', size: 'Standard', TrangThai: 'ConMon' },
  // CN03: Chỉ mở bán Cà Phê Sữa Đá (M, L) và Combo (CB01)
  { MaChiNhanh: 'CN03', MaSanPham: 'SP01', size: 'M', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN03', MaSanPham: 'SP01', size: 'L', TrangThai: 'ConMon' },
  { MaChiNhanh: 'CN03', MaSanPham: 'CB01', size: 'Standard', TrangThai: 'ConMon' },
];

export const INITIAL_HANG_HOI_VIEN: HangHoiVien[] = [
  { MaHang: 'H01', TenHang: 'Thành viên', DiemTichLuyToiThieu: 0, TiLeChietKhau: 0 },
  { MaHang: 'H02', TenHang: 'Bạc', DiemTichLuyToiThieu: 200, TiLeChietKhau: 5 },
  { MaHang: 'H03', TenHang: 'Vàng', DiemTichLuyToiThieu: 500, TiLeChietKhau: 10 },
  { MaHang: 'H04', TenHang: 'Kim Cương', DiemTichLuyToiThieu: 1000, TiLeChietKhau: 15 },
];

export const INITIAL_KHACH_HANG: KhachHang[] = [
  {
    MaKH: 'KH01',
    Ho: 'Nguyễn Đình',
    Ten: 'Huy',
    Email: 'huy.nguyen@hcmut.edu.vn',
    DiemThuong: 280,
    DiemTichLuy: 340,
  },
  {
    MaKH: 'KH02',
    Ho: 'Võ Văn Gia',
    Ten: 'Khánh',
    Email: 'khanh.vo@hcmut.edu.vn',
    DiemThuong: 520,
    DiemTichLuy: 610,
  },
  {
    MaKH: 'KH03',
    Ho: 'Nguyễn An',
    Ten: 'Nhật',
    Email: 'nhat.nguyen@hcmut.edu.vn',
    DiemThuong: 90,
    DiemTichLuy: 150,
  },
];

export const INITIAL_THUOC_HANG: ThuocHang[] = [
  { MaKH: 'KH01', MaHang: 'H01', ThoiDiemLenHang: '2026-01-10' },
  { MaKH: 'KH01', MaHang: 'H02', ThoiDiemLenHang: '2026-06-15' },
  { MaKH: 'KH02', MaHang: 'H01', ThoiDiemLenHang: '2026-01-05' },
  { MaKH: 'KH02', MaHang: 'H02', ThoiDiemLenHang: '2026-03-20' },
  { MaKH: 'KH02', MaHang: 'H03', ThoiDiemLenHang: '2026-08-12' },
  { MaKH: 'KH03', MaHang: 'H01', ThoiDiemLenHang: '2026-09-01' },
];

export const INITIAL_DON_HANG: DonHang[] = [
  {
    MaDonHang: 'DH001',
    ThoiGianDat: '2026-12-02 09:15:00',
    KenhDatHang: 'UngDung',
    PTThanhToan: 'ChuyenKhoan',
    TrangThaiDon: 'HoanThanh',
    TrangThaiThanhToan: 'DaThanhToan',
    DiaChiNhan: null,
    MaKH: 'KH01',
    MaNV: 'NV01',
    MaChiNhanh: 'CN01',
    TongTien: 84000,
    DiemThuongNhanDuoc: 8,
    DiemTichLuyNhanDuoc: 8,
  },
];

export const INITIAL_DONG_DON_HANG: DongDonHang[] = [
  {
    MaDonHang: 'DH001',
    STTDong: 1,
    SoLuong: 1,
    DonGia: 35000,
    GhiChu: 'Ít đá, ít ngọt',
    MaSanPham: 'SP01',
    size: 'M',
  },
  {
    MaDonHang: 'DH001',
    STTDong: 2,
    SoLuong: 1,
    DonGia: 49000,
    GhiChu: 'Thêm đào',
    MaSanPham: 'SP02',
    size: 'M',
  },
];

export const INITIAL_VOUCHER: Voucher[] = [
  {
    MaVoucher: 'VC_GIAM20K',
    TenVoucher: 'Giảm 20.000đ đơn từ 60K',
    LoaiVoucher: 'PhoThong',
    LoaiUuDai: 'TienCoDinh',
    GiaTriUuDai: 20000,
    SoDiemCanDoi: 50,
    TongSoLuongPhatHanh: 100,
    SoTienGiamToiDa: 20000,
    DieuKienApDung: 60000,
    MaKM: null,
  },
  {
    MaVoucher: 'VC_GIAM25PCT',
    TenVoucher: 'Giảm 25% (tối đa 35.000đ)',
    LoaiVoucher: 'ChienDich',
    LoaiUuDai: 'PhanTram',
    GiaTriUuDai: 25,
    SoDiemCanDoi: 80,
    TongSoLuongPhatHanh: 50,
    SoTienGiamToiDa: 35000,
    DieuKienApDung: 50000,
    MaKM: 'KM01',
  },
  {
    MaVoucher: 'VC_GIAM50K',
    TenVoucher: 'Giảm 50.000đ đơn từ 120K',
    LoaiVoucher: 'PhoThong',
    LoaiUuDai: 'TienCoDinh',
    GiaTriUuDai: 50000,
    SoDiemCanDoi: 120,
    TongSoLuongPhatHanh: 30,
    SoTienGiamToiDa: 50000,
    DieuKienApDung: 120000,
    MaKM: null,
  },
];

export const INITIAL_VOUCHER_CA_NHAN: VoucherCaNhan[] = [
  {
    MaVoucher: 'VC_GIAM20K',
    ID: 1,
    NgayNhan: '2026-11-25',
    HanSuDung: '2026-12-31',
    TrangThai: 'ChuaSuDung',
    MaNguoiSoHuu: 'KH01',
    MaDonHang: null,
    SoTienThucGiam: 0,
  },
  {
    MaVoucher: 'VC_GIAM25PCT',
    ID: 1,
    NgayNhan: '2026-11-20',
    HanSuDung: '2026-12-25',
    TrangThai: 'ChuaSuDung',
    MaNguoiSoHuu: 'KH02',
    MaDonHang: null,
    SoTienThucGiam: 0,
  },
];
