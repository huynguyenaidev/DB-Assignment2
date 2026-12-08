USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- PHẦN 1: KIỂM TRA DANH SÁCH SỐ LƯỢNG BẢNG VÀ RÀNG BUỘC ĐÃ TẠO
SELECT COUNT(*) AS TongSoBang FROM sys.tables;

SELECT
    ROW_NUMBER() OVER (ORDER BY name) AS STT,
    name                              AS TenBang
FROM sys.tables
ORDER BY name;

SELECT COUNT(*) AS TongSoRangBuocCheck FROM sys.check_constraints;

SELECT
    ROW_NUMBER() OVER (ORDER BY OBJECT_NAME(parent_object_id), name) AS STT,
    OBJECT_NAME(parent_object_id)                                    AS TenBang,
    name                                                             AS TenRangBuocCheck,
    definition                                                       AS DinhNghia
FROM sys.check_constraints
ORDER BY TenBang, TenRangBuocCheck;
GO

-- PHẦN 2: KIỂM THỬ
DECLARE @PassCount INT = 0;
DECLARE @FailCount INT = 0;

PRINT N'=== [1.1.Demo] KIỂM THỬ RÀNG BUỘC ===';

-- 1. CK_ChiNhanh_TrangThai: Trạng thái chi nhánh không hợp lệ
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua)
    VALUES ('CN_ERR', N'CN Lỗi Trạng Thái', N'TP.HCM', 'KhongHopLe', '07:00:00', '22:00:00');
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [01] CK_ChiNhanh_TrangThai: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [01] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChiNhanh_TrangThai): ' + ERROR_MESSAGE();
END CATCH;

-- 2. CK_ChiNhanh_GioHoatDong: Giờ đóng cửa <= giờ mở cửa
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua)
    VALUES ('CN_ERR', N'CN Lỗi Giờ', N'TP.HCM', 'DangMoBan', '22:00:00', '07:00:00');
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [02] CK_ChiNhanh_GioHoatDong: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [02] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChiNhanh_GioHoatDong): ' + ERROR_MESSAGE();
END CATCH;

-- 3. CK_ChiNhanh_ToaDo: Kinh độ ngoài phạm vi [-180, 180]
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ChiNhanh SET KinhDo = 200.000000 WHERE MaChiNhanh = 'CN01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [03] CK_ChiNhanh_ToaDo: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [03] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChiNhanh_ToaDo): ' + ERROR_MESSAGE();
END CATCH;

-- 4. CK_ChiNhanh_QuanLy_NgayBoNhiem: Có MaQuanLy nhưng NgayBoNhiem IS NULL
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ChiNhanh SET NgayBoNhiem = NULL WHERE MaChiNhanh = 'CN01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [04] CK_ChiNhanh_QuanLy_NgayBoNhiem: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [04] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChiNhanh_QuanLy_NgayBoNhiem): ' + ERROR_MESSAGE();
END CATCH;

-- 5. CK_NguoiDung_GioiTinh: Giới tính ngoài Nam / Nữ / Khác
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.NguoiDung SET GioiTinh = N'SaiGT' WHERE MaNguoiDung = 'KH01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [05] CK_NguoiDung_GioiTinh: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [05] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NguoiDung_GioiTinh): ' + ERROR_MESSAGE();
END CATCH;

-- 6. CK_NguoiDung_NgaySinh: Ngày sinh trong tương lai (>= ngày hiện tại)
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.NguoiDung SET NgaySinh = '2099-01-01' WHERE MaNguoiDung = 'KH01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [06] CK_NguoiDung_NgaySinh: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [06] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NguoiDung_NgaySinh): ' + ERROR_MESSAGE();
END CATCH;

-- 7. CK_NhanVien_CCCD: CCCD không đủ 12 chữ số hoặc chứa ký tự không phải số
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.NhanVien SET CCCD = '12345ABC' WHERE MaNV = 'NV01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [07] CK_NhanVien_CCCD: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [07] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NhanVien_CCCD): ' + ERROR_MESSAGE();
END CATCH;

-- 8. CK_NhanVien_TrangThai: Trạng thái nhân viên không hợp lệ
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.NhanVien SET TrangThai = 'SaiTrangThai' WHERE MaNV = 'NV01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [08] CK_NhanVien_TrangThai: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [08] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NhanVien_TrangThai): ' + ERROR_MESSAGE();
END CATCH;

-- 9. CK_NhanVien_GiamSat: Nhân viên tự giám sát chính mình
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.NhanVien SET MaNguoiGiamSat = 'NV01' WHERE MaNV = 'NV01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [09] CK_NhanVien_GiamSat: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [09] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NhanVien_GiamSat): ' + ERROR_MESSAGE();
END CATCH;

-- 10. CK_NhanVien_BangCap_NamCap: Năm cấp bằng cấp < 1950 hoặc > năm hiện tại
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.NhanVien_BangCap
    SET NamCap = 1900
    WHERE MaNV = 'NV01' AND BangCap = N'Đại học';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [10] CK_NhanVien_BangCap_NamCap: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [10] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NhanVien_BangCap_NamCap): ' + ERROR_MESSAGE();
END CATCH;

-- 11. CK_PhanCongCa_TrangThai: Trạng thái phân công ca không hợp lệ
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.PhanCongCa
    SET TrangThai = 'SaiTrangThai'
    WHERE MaNV = 'NV02' AND NgayTruc = '2026-12-09' AND KhungGio = 'Sang';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [11] CK_PhanCongCa_TrangThai: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [11] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_PhanCongCa_TrangThai): ' + ERROR_MESSAGE();
END CATCH;

-- 12. CK_KhachHang_Diem: Điểm thưởng âm
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.KhachHang SET DiemThuong = -10 WHERE MaKH = 'KH01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [12] CK_KhachHang_Diem: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [12] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_KhachHang_Diem): ' + ERROR_MESSAGE();
END CATCH;

-- 13. CK_HangHoiVien_ChinhSach: Tỉ lệ chiết khấu vượt quá 100%
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.HangHoiVien SET TiLeChietKhau = 120.00 WHERE MaHang = 'H01';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [13] CK_HangHoiVien_ChinhSach: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [13] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_HangHoiVien_ChinhSach): ' + ERROR_MESSAGE();
END CATCH;

-- 14. CK_ChienDichKM_ThoiGian: Thời gian kết thúc <= thời gian bắt đầu
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ChienDichKhuyenMai (MaKM, TenKM, ThoiGianBatDau, ThoiGianKetThuc)
    VALUES ('KM_ERR', N'KM Lỗi Ngày', '2026-12-31', '2026-12-01');
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [14] CK_ChienDichKM_ThoiGian: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [14] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChienDichKM_ThoiGian): ' + ERROR_MESSAGE();
END CATCH;

-- 15. CK_Voucher_Loai: Voucher loại ChienDich nhưng không gắn MaKM
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, MaKM)
    VALUES ('VC_ERR_LOAI', N'Voucher Chiến dịch thiếu MaKM', 'ChienDich', 'TienCoDinh', 10000, NULL);
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [15] CK_Voucher_Loai: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [15] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_Voucher_Loai): ' + ERROR_MESSAGE();
END CATCH;

-- 16. CK_Voucher_GiaTri: Voucher giảm phần trăm > 100%
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, MaKM)
    VALUES ('VC_ERR_GT', N'Giảm 150%', 'PhoThong', 'PhanTram', 150, NULL);
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [16] CK_Voucher_GiaTri: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [16] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_Voucher_GiaTri): ' + ERROR_MESSAGE();
END CATCH;

-- 17. CK_VoucherCaNhan_HopLe: Hạn sử dụng nhỏ hơn ngày nhận
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES ('VC_GIAM20K', 999, '2026-12-10', '2026-12-01', 'ChuaSuDung', 'KH01', NULL, 0);
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [17] CK_VoucherCaNhan_HopLe: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [17] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_VoucherCaNhan_HopLe): ' + ERROR_MESSAGE();
END CATCH;

-- 18. CK_SanPham_Size_GiaGiam: Size không thuộc S / M / L / Standard
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.SanPham (MaSanPham, size, TenSanPham, MaDanhMuc)
    VALUES ('SP_ERR', 'XXL', N'Sản phẩm lỗi size', 'DM01');
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [18] CK_SanPham_Size_GiaGiam: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [18] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_SanPham_Size_GiaGiam): ' + ERROR_MESSAGE();
END CATCH;

-- 19. CK_LichSuGia_MucGia: Mức giá áp dụng <= 0
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.LichSuGia (MaSanPham, size, NgayCoHieuLuc, MucGiaApDung)
    VALUES ('SP01', 'M', '2026-06-01', 0);
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [19] CK_LichSuGia_MucGia: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [19] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_LichSuGia_MucGia): ' + ERROR_MESSAGE();
END CATCH;

-- 20. CK_DoAn_ThongTin: Hạn sử dụng đồ ăn nhỏ hơn ngày nhập
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.DoAn
    SET HanSuDung = '2026-11-01'
    WHERE MaSanPham = 'SP04' AND size = 'Standard';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [20] CK_DoAn_ThongTin: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [20] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DoAn_ThongTin): ' + ERROR_MESSAGE();
END CATCH;

-- 21. CK_Topping_TrongLuong: Trọng lượng topping <= 0
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.Topping
    SET TrongLuong = 0
    WHERE MaSanPham = 'SP05' AND size = 'Standard';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [21] CK_Topping_TrongLuong: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [21] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_Topping_TrongLuong): ' + ERROR_MESSAGE();
END CATCH;

-- 22. CK_DoUong_DungTich: Dung tích đồ uống <= 0
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.DoUong
    SET DungTich = -100
    WHERE MaSanPham = 'SP01' AND size = 'M';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [22] CK_DoUong_DungTich: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [22] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DoUong_DungTich): ' + ERROR_MESSAGE();
END CATCH;

-- 23. CK_ComboBaoGomSP_HopLe: Combo chứa trực tiếp chính nó
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ComboBaoGomSP (MaCombo, sizeCombo, MaSanPham, sizeSanPham, SoLuong)
    VALUES ('CB01', 'Standard', 'CB01', 'Standard', 1);
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [23] CK_ComboBaoGomSP_HopLe: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [23] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ComboBaoGomSP_HopLe): ' + ERROR_MESSAGE();
END CATCH;

-- 24. CK_ChiNhanhBaoGomSP_TrangThai: Trạng thái món tại chi nhánh không hợp lệ
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ChiNhanhBaoGomSP
    SET TrangThai = 'SaiTrangThai'
    WHERE MaChiNhanh = 'CN01' AND MaSanPham = 'SP01' AND size = 'M';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [24] CK_ChiNhanhBaoGomSP_TrangThai: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [24] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChiNhanhBaoGomSP_TrangThai): ' + ERROR_MESSAGE();
END CATCH;

-- 25. CK_DonHang_TrangThai_Kenh: Phương thức thanh toán không hợp lệ
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.DonHang SET PTThanhToan = 'Crypto' WHERE MaDonHang = 'DH007';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [25] CK_DonHang_TrangThai_Kenh: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [25] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DonHang_TrangThai_Kenh): ' + ERROR_MESSAGE();
END CATCH;

-- 26. CK_DonHang_DanhGia_Diem_Tien: Chấm số sao ngoài khoảng 1..5
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.DonHang SET SoSao = 6 WHERE MaDonHang = 'DH001';
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [26] CK_DonHang_DanhGia_Diem_Tien: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [26] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DonHang_DanhGia_Diem_Tien): ' + ERROR_MESSAGE();
END CATCH;

-- 27. CK_DonHang_NguoiDat: Đặt qua ứng dụng (UngDung) nhưng MaKH IS NULL
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_ERR_ND', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', NULL, 'NV01', 'CN01');
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [27] CK_DonHang_NguoiDat: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [27] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DonHang_NguoiDat): ' + ERROR_MESSAGE();
END CATCH;

-- 28. CK_DongDonHang_HopLe: Số lượng dòng đơn hàng <= 0
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH007', 99, 0, 35000, 'SP01', 'M');
    ROLLBACK TRAN;
    SET @FailCount += 1;
    PRINT N'FAIL [28] CK_DongDonHang_HopLe: Không chặn dữ liệu sai!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @PassCount += 1;
    PRINT N'PASS [28] (Lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DongDonHang_HopLe): ' + ERROR_MESSAGE();
END CATCH;

PRINT N'====================================================================';
PRINT N'TỔNG KẾT KIỂM THỬ CHECK CONSTRAINTS: PASS = '
    + CAST(@PassCount AS NVARCHAR(10))
    + N' / 28 | FAIL = '
    + CAST(@FailCount AS NVARCHAR(10));
PRINT N'====================================================================';
GO
