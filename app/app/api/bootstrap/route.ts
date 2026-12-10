import { NextResponse, connection } from 'next/server';
import { getPool, sqlErrorResponse } from '@/app/lib/db';

// Nạp toàn bộ dữ liệu thực từ SQL Server theo đúng cấu trúc app/app/lib/types.ts
export async function GET() {
  await connection();
  try {
    const pool = await getPool();

    const [
      danhMucsRes,
      sanPhamsRes,
      chiNhanhsRes,
      chiNhanhSanPhamsRes,
      khachHangsRes,
      hangHoiViensRes,
      thuocHangsRes,
      donHangsRes,
      dongDonHangsRes,
      vouchersRes,
      voucherCaNhansRes,
      comboItemsRes,
      productToppingsRes,
    ] = await Promise.all([
      pool.request().query(`
        SELECT MaDanhMuc, TenDanhMuc, ISNULL(MoTa, N'') AS MoTa
        FROM dbo.DanhMuc
        ORDER BY MaDanhMuc;
      `),
      pool.request().query(`
        SELECT
          sp.MaSanPham,
          sp.size,
          sp.TenSanPham,
          ISNULL(sp.MoTa, N'') AS MoTa,
          CAST(sp.GiaGiamThem AS FLOAT) AS GiaGiamThem,
          ISNULL(sp.Nhan, N'') AS Nhan,
          sp.MaDanhMuc,
          CAST(ISNULL(gia.MucGiaApDung, 0) AS FLOAT) AS MucGiaApDung,
          CASE
            WHEN du.MaSanPham IS NOT NULL THEN 'DoUong'
            WHEN da.MaSanPham IS NOT NULL THEN 'DoAn'
            WHEN tp.MaSanPham IS NOT NULL THEN 'Topping'
            WHEN cb.MaCombo   IS NOT NULL THEN 'Combo'
            ELSE 'DoUong'
          END AS LoaiSP,
          du.DungTich,
          CAST(da.DinhLuong AS FLOAT) AS DinhLuong,
          CONVERT(VARCHAR(10), da.NgayNhap, 23) AS NgayNhap,
          CONVERT(VARCHAR(10), da.HanSuDung, 23) AS HanSuDung,
          da.CachBaoQuan,
          CAST(tp.TrongLuong AS FLOAT) AS TrongLuong,
          img.HinhAnh
        FROM dbo.SanPham AS sp
        LEFT JOIN dbo.DoUong  AS du ON sp.MaSanPham = du.MaSanPham AND sp.size = du.size
        LEFT JOIN dbo.DoAn    AS da ON sp.MaSanPham = da.MaSanPham AND sp.size = da.size
        LEFT JOIN dbo.Topping AS tp ON sp.MaSanPham = tp.MaSanPham AND sp.size = tp.size
        LEFT JOIN dbo.Combo   AS cb ON sp.MaSanPham = cb.MaCombo   AND sp.size = cb.size
        OUTER APPLY (
          SELECT TOP (1) lg.MucGiaApDung
          FROM dbo.LichSuGia AS lg
          WHERE lg.MaSanPham = sp.MaSanPham
            AND lg.size = sp.size
            AND lg.NgayCoHieuLuc <= CAST(GETDATE() AS DATE)
          ORDER BY lg.NgayCoHieuLuc DESC
        ) AS gia
        OUTER APPLY (
          SELECT TOP (1) h.HinhAnh
          FROM dbo.HinhAnh_SanPham AS h
          WHERE h.MaSanPham = sp.MaSanPham AND h.size = sp.size
          ORDER BY h.HinhAnh ASC
        ) AS img
        ORDER BY sp.MaSanPham, sp.size;
      `),
      pool.request().query(`
        SELECT
          MaChiNhanh,
          TenChiNhanh,
          DiaChi,
          TrangThai,
          LEFT(CONVERT(VARCHAR(8), GioMoCua, 108), 5) AS GioMoCua,
          LEFT(CONVERT(VARCHAR(8), GioDongCua, 108), 5) AS GioDongCua
        FROM dbo.ChiNhanh
        ORDER BY MaChiNhanh;
      `),
      pool.request().query(`
        SELECT MaChiNhanh, MaSanPham, size, TrangThai
        FROM dbo.ChiNhanhBaoGomSP
        ORDER BY MaChiNhanh, MaSanPham, size;
      `),
      pool.request().query(`
        SELECT
          kh.MaKH,
          nd.Ho,
          nd.Ten,
          kh.Email,
          kh.DiemThuong,
          kh.DiemTichLuy
        FROM dbo.KhachHang AS kh
        INNER JOIN dbo.NguoiDung AS nd ON kh.MaKH = nd.MaNguoiDung
        ORDER BY kh.MaKH;
      `),
      pool.request().query(`
        SELECT
          MaHang,
          TenHang,
          DiemTichLuyToiThieu,
          CAST(TiLeChietKhau AS FLOAT) AS TiLeChietKhau
        FROM dbo.HangHoiVien
        ORDER BY DiemTichLuyToiThieu ASC;
      `),
      pool.request().query(`
        SELECT
          MaKH,
          MaHang,
          CONVERT(VARCHAR(10), ThoiDiemLenHang, 23) AS ThoiDiemLenHang
        FROM dbo.ThuocHang
        ORDER BY MaKH, ThoiDiemLenHang ASC;
      `),
      pool.request().query(`
        SELECT
          MaDonHang,
          CONVERT(VARCHAR(19), ThoiGianDat, 120) AS ThoiGianDat,
          KenhDatHang,
          PTThanhToan,
          TrangThaiDon,
          TrangThaiThanhToan,
          DiaChiNhan,
          MaKH,
          MaNV,
          MaChiNhanh,
          CAST(TongTien AS FLOAT) AS TongTien,
          DiemThuongNhanDuoc,
          DiemTichLuyNhanDuoc
        FROM dbo.DonHang
        ORDER BY ThoiGianDat DESC, MaDonHang DESC;
      `),
      pool.request().query(`
        SELECT
          MaDonHang,
          STTDong,
          SoLuong,
          CAST(DonGia AS FLOAT) AS DonGia,
          ISNULL(GhiChu, N'') AS GhiChu,
          MaSanPham,
          size
        FROM dbo.DongDonHang
        ORDER BY MaDonHang, STTDong ASC;
      `),
      pool.request().query(`
        SELECT
          MaVoucher,
          TenVoucher,
          LoaiVoucher,
          LoaiUuDai,
          CAST(GiaTriUuDai AS FLOAT) AS GiaTriUuDai,
          SoDiemCanDoi,
          TongSoLuongPhatHanh,
          CAST(SoTienGiamToiDa AS FLOAT) AS SoTienGiamToiDa,
          CAST(DieuKienApDung AS FLOAT) AS DieuKienApDung,
          MaKM
        FROM dbo.Voucher
        ORDER BY SoDiemCanDoi ASC, MaVoucher ASC;
      `),
      pool.request().query(`
        SELECT
          MaVoucher,
          ID,
          CONVERT(VARCHAR(10), NgayNhan, 23) AS NgayNhan,
          CONVERT(VARCHAR(10), HanSuDung, 23) AS HanSuDung,
          TrangThai,
          MaNguoiSoHuu,
          MaDonHang,
          CAST(SoTienThucGiam AS FLOAT) AS SoTienThucGiam
        FROM dbo.VoucherCaNhan
        ORDER BY MaNguoiSoHuu, HanSuDung ASC, ID ASC;
      `),
      pool.request().query(`
        SELECT MaCombo, sizeCombo, MaSanPham, sizeSanPham, SoLuong
        FROM dbo.ComboBaoGomSP
        ORDER BY MaCombo, sizeCombo, MaSanPham, sizeSanPham;
      `),
      pool.request().query(`
        SELECT MaDoUong AS MaSanPham, SizeDoUong AS size, MaTopping, SizeTopping
        FROM dbo.DoUong_Topping
        UNION ALL
        SELECT MaDoAn AS MaSanPham, SizeDoAn AS size, MaTopping, SizeTopping
        FROM dbo.DoAn_Topping
        ORDER BY MaSanPham, size, MaTopping, SizeTopping;
      `),
    ]);

    return NextResponse.json({
      ok: true,
      data: {
        danhMucs: danhMucsRes.recordset,
        sanPhams: sanPhamsRes.recordset,
        chiNhanhs: chiNhanhsRes.recordset,
        chiNhanhSanPhams: chiNhanhSanPhamsRes.recordset,
        khachHangs: khachHangsRes.recordset,
        hangHoiViens: hangHoiViensRes.recordset,
        thuocHangs: thuocHangsRes.recordset,
        donHangs: donHangsRes.recordset,
        dongDonHangs: dongDonHangsRes.recordset,
        vouchers: vouchersRes.recordset,
        voucherCaNhans: voucherCaNhansRes.recordset,
        comboItems: comboItemsRes.recordset,
        productToppings: productToppingsRes.recordset,
      },
    });
  } catch (err) {
    return sqlErrorResponse(err);
  }
}
