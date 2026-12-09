'use client';

import React, { createContext, useContext, useState } from 'react';
import {
  ChiNhanh,
  ChiNhanhBaoGomSP,
  DanhMuc,
  DongDonHang,
  DonHang,
  HangHoiVien,
  KhachHang,
  SanPham,
  SqlLogEntry,
  ThuocHang,
  Voucher,
  VoucherCaNhan,
} from './types';
import {
  INITIAL_CHI_NHANH,
  INITIAL_CN_SAN_PHAM,
  INITIAL_DANH_MUC,
  INITIAL_DONG_DON_HANG,
  INITIAL_DON_HANG,
  INITIAL_HANG_HOI_VIEN,
  INITIAL_KHACH_HANG,
  INITIAL_SAN_PHAM,
  INITIAL_THUOC_HANG,
  INITIAL_VOUCHER,
  INITIAL_VOUCHER_CA_NHAN,
} from './mockDb';

export interface DbActionResult {
  ok: boolean;
  message: string;
}

interface DbContextType {
  danhMucs: DanhMuc[];
  sanPhams: SanPham[];
  chiNhanhs: ChiNhanh[];
  chiNhanhSanPhams: ChiNhanhBaoGomSP[];
  khachHangs: KhachHang[];
  hangHoiViens: HangHoiVien[];
  thuocHangs: ThuocHang[];
  donHangs: DonHang[];
  dongDonHangs: DongDonHang[];
  vouchers: Voucher[];
  voucherCaNhans: VoucherCaNhan[];
  sqlLogs: SqlLogEntry[];
  clearLogs: () => void;

  // Mục 2.1: Thủ tục CRUD bảng SanPham
  spInsertSanPham: (sp: SanPham) => DbActionResult;
  spUpdateSanPham: (sp: SanPham) => DbActionResult;
  spDeleteSanPham: (MaSanPham: string, size: string) => DbActionResult;

  // Quản lý thực đơn chi nhánh (ChiNhanhBaoGomSP)
  setBranchProductStatus: (
    MaChiNhanh: string,
    MaSanPham: string,
    size: string,
    status: 'ConMon' | 'TamHet' | 'KhongBan'
  ) => DbActionResult;

  // Mục 2.2: Thao tác trên DongDonHang & DonHang kích hoạt Trigger
  createNewOrder: (MaKH: string, MaChiNhanh: string, KenhDatHang: 'TaiQuay' | 'UngDung') => string;
  addDongDonHang: (MaDonHang: string, MaSanPham: string, size: string, SoLuong: number, GhiChu: string) => DbActionResult;
  updateDongDonHang: (MaDonHang: string, STTDong: number, SoLuong: number, GhiChu: string) => DbActionResult;
  deleteDongDonHang: (MaDonHang: string, STTDong: number) => DbActionResult;
  completeDonHang: (MaDonHang: string, appliedVouchers: { MaVoucher: string; ID: number }[]) => DbActionResult;

  // Mục 2.3: Thủ tục đổi điểm lấy nhiều voucher & nâng hạng
  spDoiDiemLayVoucher: (MaKH: string, MaVoucher: string, SoLuongDoi: number) => DbActionResult;

  // Mục 2.4: Hàm tính tổng tiền giảm giá cho đơn hàng
  fnTinhTongGiamGiaDonHang: (
    MaKH: string | null,
    TongTien: number,
    selectedVouchers: { MaVoucher: string; ID: number }[]
  ) => {
    giamHang: number;
    giamVoucher: number;
    tongGiam: number;
    chiTiet: string[];
    voucherDiscounts: { MaVoucher: string; ID: number; soTienThucGiam: number }[];
  };

  // Helper
  getCurrentRank: (MaKH: string) => HangHoiVien;
}

const DbContext = createContext<DbContextType | undefined>(undefined);

export function DbProvider({ children }: { children: React.ReactNode }) {
  const [danhMucs] = useState<DanhMuc[]>(INITIAL_DANH_MUC);
  const [sanPhams, setSanPhams] = useState<SanPham[]>(INITIAL_SAN_PHAM);
  const [chiNhanhs] = useState<ChiNhanh[]>(INITIAL_CHI_NHANH);
  const [chiNhanhSanPhams, setChiNhanhSanPhams] = useState<ChiNhanhBaoGomSP[]>(INITIAL_CN_SAN_PHAM);
  const [khachHangs, setKhachHangs] = useState<KhachHang[]>(INITIAL_KHACH_HANG);
  const [hangHoiViens] = useState<HangHoiVien[]>(INITIAL_HANG_HOI_VIEN);
  const [thuocHangs, setThuocHangs] = useState<ThuocHang[]>(INITIAL_THUOC_HANG);
  const [donHangs, setDonHangs] = useState<DonHang[]>(INITIAL_DON_HANG);
  const [dongDonHangs, setDongDonHangs] = useState<DongDonHang[]>(INITIAL_DONG_DON_HANG);
  const [vouchers] = useState<Voucher[]>(INITIAL_VOUCHER);
  const [voucherCaNhans, setVoucherCaNhans] = useState<VoucherCaNhan[]>(INITIAL_VOUCHER_CA_NHAN);
  const [sqlLogs, setSqlLogs] = useState<SqlLogEntry[]>([]);

  const pushLog = (type: SqlLogEntry['type'], title: string, detail: string) => {
    const now = new Date();
    const time = now.toTimeString().slice(0, 8);
    setSqlLogs((prev) => [
      { id: `${Date.now()}-${Math.random()}`, timestamp: time, type, title, detail },
      ...prev.slice(0, 14),
    ]);
  };

  const clearLogs = () => setSqlLogs([]);

  const getCurrentRank = (MaKH: string): HangHoiVien => {
    const ownedIds = thuocHangs.filter((t) => t.MaKH === MaKH).map((t) => t.MaHang);
    const ranks = hangHoiViens
      .filter((h) => ownedIds.includes(h.MaHang))
      .sort((a, b) => b.DiemTichLuyToiThieu - a.DiemTichLuyToiThieu);
    return ranks[0] ?? hangHoiViens[0];
  };

  const syncRankForCustomer = (
    MaKH: string,
    diemTichLuy: number,
    today: string
  ): HangHoiVien[] => {
    const currentOwnedRanks = thuocHangs.filter((t) => t.MaKH === MaKH).map((t) => t.MaHang);
    const eligibleNewRanks = hangHoiViens
      .filter((h) => diemTichLuy >= h.DiemTichLuyToiThieu && !currentOwnedRanks.includes(h.MaHang))
      .sort((a, b) => a.DiemTichLuyToiThieu - b.DiemTichLuyToiThieu);

    if (eligibleNewRanks.length > 0) {
      setThuocHangs((prev) => [
        ...prev,
        ...eligibleNewRanks.map((r) => ({ MaKH, MaHang: r.MaHang, ThoiDiemLenHang: today })),
      ]);
    }
    return eligibleNewRanks;
  };

  // ==================== MỤC 2.1: CRUD SanPham ====================
  const spInsertSanPham = (sp: SanPham): DbActionResult => {
    if (!sp.MaSanPham.trim() || !sp.TenSanPham.trim()) {
      return { ok: false, message: 'Lỗi: Mã sản phẩm và Tên sản phẩm không được để trống.' };
    }
    if (sp.GiaGiamThem < 0 || sp.MucGiaApDung <= 0) {
      return { ok: false, message: 'Lỗi: Giá bán phải > 0 và Giá giảm thêm phải >= 0.' };
    }
    const exists = sanPhams.some(
      (x) => x.MaSanPham.toUpperCase() === sp.MaSanPham.trim().toUpperCase() && x.size === sp.size
    );
    if (exists) {
      return {
        ok: false,
        message: `Lỗi SQL (2627): Sản phẩm (${sp.MaSanPham}, size ${sp.size}) đã tồn tại!`,
      };
    }
    if (!danhMucs.some((d) => d.MaDanhMuc === sp.MaDanhMuc)) {
      return { ok: false, message: `Lỗi FK: Danh mục ${sp.MaDanhMuc} không tồn tại.` };
    }

    const newItem: SanPham = {
      ...sp,
      MaSanPham: sp.MaSanPham.trim().toUpperCase(),
      TenSanPham: sp.TenSanPham.trim(),
    };
    setSanPhams((prev) => [...prev, newItem]);
    pushLog(
      'SP_2_1',
      'EXEC sp_InsertSanPham',
      `INSERT INTO SanPham VALUES ('${newItem.MaSanPham}', '${newItem.size}', N'${newItem.TenSanPham}', ...)`
    );
    return { ok: true, message: `Đã thêm sản phẩm ${newItem.TenSanPham} (${newItem.size}) thành công.` };
  };

  const spUpdateSanPham = (sp: SanPham): DbActionResult => {
    const idx = sanPhams.findIndex((x) => x.MaSanPham === sp.MaSanPham && x.size === sp.size);
    if (idx === -1) {
      return { ok: false, message: `Lỗi: Không tìm thấy sản phẩm (${sp.MaSanPham}, ${sp.size}).` };
    }
    if (sp.GiaGiamThem < 0 || sp.MucGiaApDung <= 0) {
      return { ok: false, message: 'Lỗi: Giá bán phải > 0 và Giá giảm thêm phải >= 0.' };
    }
    setSanPhams((prev) => prev.map((x, i) => (i === idx ? sp : x)));
    pushLog(
      'SP_2_1',
      'EXEC sp_UpdateSanPham',
      `UPDATE SanPham SET TenSanPham = N'${sp.TenSanPham}', GiaGiamThem = ${sp.GiaGiamThem} WHERE MaSanPham = '${sp.MaSanPham}' AND size = '${sp.size}'`
    );
    return { ok: true, message: `Đã cập nhật ${sp.TenSanPham} (${sp.size}).` };
  };

  const spDeleteSanPham = (MaSanPham: string, size: string): DbActionResult => {
    const inOrder = dongDonHangs.some((d) => d.MaSanPham === MaSanPham && d.size === size);
    if (inOrder) {
      pushLog(
        'SP_2_1',
        'EXEC sp_DeleteSanPham (BLOCKED)',
        `THROW 50001: Không thể xóa (${MaSanPham}, ${size}) vì đã phát sinh trong DongDonHang.`
      );
      return {
        ok: false,
        message: `Ngoại lệ (50001): Sản phẩm (${MaSanPham}, ${size}) đã có trong đơn hàng, không thể xóa!`,
      };
    }
    setSanPhams((prev) => prev.filter((x) => !(x.MaSanPham === MaSanPham && x.size === size)));
    setChiNhanhSanPhams((prev) =>
      prev.filter((x) => !(x.MaSanPham === MaSanPham && x.size === size))
    );
    pushLog(
      'SP_2_1',
      'EXEC sp_DeleteSanPham',
      `DELETE FROM SanPham WHERE MaSanPham = '${MaSanPham}' AND size = '${size}'`
    );
    return { ok: true, message: `Đã xóa sản phẩm (${MaSanPham}, ${size}).` };
  };

  const setBranchProductStatus = (
    MaChiNhanh: string,
    MaSanPham: string,
    size: string,
    status: 'ConMon' | 'TamHet' | 'KhongBan'
  ): DbActionResult => {
    if (status === 'KhongBan') {
      setChiNhanhSanPhams((prev) =>
        prev.filter(
          (x) => !(x.MaChiNhanh === MaChiNhanh && x.MaSanPham === MaSanPham && x.size === size)
        )
      );
      pushLog(
        'SP_2_1',
        'DELETE ChiNhanhBaoGomSP',
        `DELETE FROM ChiNhanhBaoGomSP WHERE MaChiNhanh='${MaChiNhanh}' AND MaSanPham='${MaSanPham}' AND size='${size}'`
      );
      return {
        ok: true,
        message: `Đã ngưng bán (${MaSanPham} - ${size}) tại chi nhánh ${MaChiNhanh}.`,
      };
    }

    setChiNhanhSanPhams((prev) => {
      const exists = prev.some(
        (x) => x.MaChiNhanh === MaChiNhanh && x.MaSanPham === MaSanPham && x.size === size
      );
      if (exists) {
        return prev.map((x) =>
          x.MaChiNhanh === MaChiNhanh && x.MaSanPham === MaSanPham && x.size === size
            ? { ...x, TrangThai: status }
            : x
        );
      }
      return [...prev, { MaChiNhanh, MaSanPham, size, TrangThai: status }];
    });

    pushLog(
      'SP_2_1',
      'UPSERT ChiNhanhBaoGomSP',
      `Cập nhật (${MaChiNhanh}, ${MaSanPham}, ${size}) -> TrangThai = '${status}'`
    );
    return {
      ok: true,
      message: `Đã cập nhật trạng thái (${MaSanPham} - ${size}) tại ${MaChiNhanh}: ${
        status === 'ConMon' ? 'Đang bán' : 'Tạm hết'
      }.`,
    };
  };

  // ==================== MỤC 2.2: Trigger DongDonHang -> DonHang ====================
  const recalcOrderTotal = (maDon: string, items: DongDonHang[]) => {
    const newTotal = items
      .filter((i) => i.MaDonHang === maDon)
      .reduce((sum, i) => sum + i.SoLuong * i.DonGia, 0);

    setDonHangs((prev) =>
      prev.map((d) => (d.MaDonHang === maDon ? { ...d, TongTien: newTotal } : d))
    );
    pushLog(
      'TRIGGER_2_2',
      'TRIGGER trg_CapNhatTongTienDonHang',
      `Tự động cập nhật DonHang('${maDon}').TongTien = ${newTotal.toLocaleString('vi-VN')}đ`
    );
  };

  const createNewOrder = (
    MaKH: string,
    MaChiNhanh: string,
    KenhDatHang: 'TaiQuay' | 'UngDung'
  ): string => {
    const maxNum = donHangs.reduce((max, d) => {
      const match = /^DH(\d+)$/i.exec(d.MaDonHang);
      return match ? Math.max(max, Number(match[1])) : max;
    }, 0);
    const newMa = `DH${String(maxNum + 1).padStart(3, '0')}`;
    const newOrder: DonHang = {
      MaDonHang: newMa,
      ThoiGianDat: new Date().toISOString().slice(0, 19).replace('T', ' '),
      KenhDatHang,
      PTThanhToan: 'ChuyenKhoan',
      TrangThaiDon: 'DangChon',
      TrangThaiThanhToan: 'ChuaThanhToan',
      DiaChiNhan: null,
      MaKH,
      MaNV: null,
      MaChiNhanh,
      TongTien: 0,
      DiemThuongNhanDuoc: 0,
      DiemTichLuyNhanDuoc: 0,
    };
    setDonHangs((prev) => [newOrder, ...prev]);
    return newMa;
  };

  const addDongDonHang = (
    MaDonHang: string,
    MaSanPham: string,
    size: string,
    SoLuong: number,
    GhiChu: string
  ): DbActionResult => {
    if (SoLuong <= 0) {
      return { ok: false, message: 'Số lượng phải lớn hơn 0.' };
    }
    const sp = sanPhams.find((x) => x.MaSanPham === MaSanPham && x.size === size);
    if (!sp) return { ok: false, message: 'Sản phẩm không tồn tại.' };

    const unitPrice = Math.max(0, sp.MucGiaApDung - sp.GiaGiamThem);
    const currentLines = dongDonHangs.filter((d) => d.MaDonHang === MaDonHang);
    const nextStt = currentLines.length > 0 ? Math.max(...currentLines.map((l) => l.STTDong)) + 1 : 1;

    const newLine: DongDonHang = {
      MaDonHang,
      STTDong: nextStt,
      SoLuong,
      DonGia: unitPrice,
      GhiChu,
      MaSanPham,
      size,
    };
    const nextItems = [...dongDonHangs, newLine];
    setDongDonHangs(nextItems);
    recalcOrderTotal(MaDonHang, nextItems);
    return { ok: true, message: `Đã thêm ${sp.TenSanPham} (${size}) vào ${MaDonHang}.` };
  };

  const updateDongDonHang = (
    MaDonHang: string,
    STTDong: number,
    SoLuong: number,
    GhiChu: string
  ): DbActionResult => {
    if (SoLuong <= 0) {
      return deleteDongDonHang(MaDonHang, STTDong);
    }
    const nextItems = dongDonHangs.map((d) =>
      d.MaDonHang === MaDonHang && d.STTDong === STTDong ? { ...d, SoLuong, GhiChu } : d
    );
    setDongDonHangs(nextItems);
    recalcOrderTotal(MaDonHang, nextItems);
    return { ok: true, message: `Đã cập nhật dòng #${STTDong}.` };
  };

  const deleteDongDonHang = (MaDonHang: string, STTDong: number): DbActionResult => {
    const nextItems = dongDonHangs.filter(
      (d) => !(d.MaDonHang === MaDonHang && d.STTDong === STTDong)
    );
    setDongDonHangs(nextItems);
    recalcOrderTotal(MaDonHang, nextItems);
    return { ok: true, message: `Đã xóa dòng #${STTDong} khỏi đơn.` };
  };

  // ==================== MỤC 2.4: Hàm tính tổng giảm giá ====================
  const fnTinhTongGiamGiaDonHang = (
    MaKH: string | null,
    TongTien: number,
    selectedVouchers: { MaVoucher: string; ID: number }[]
  ) => {
    const chiTiet: string[] = [];
    const voucherDiscounts: { MaVoucher: string; ID: number; soTienThucGiam: number }[] = [];
    let giamHang = 0;

    if (MaKH && TongTien > 0) {
      const rank = getCurrentRank(MaKH);
      if (rank.TiLeChietKhau > 0) {
        giamHang = Math.min(TongTien, Math.round((TongTien * rank.TiLeChietKhau) / 100));
        chiTiet.push(`Ưu đãi hạng ${rank.TenHang} (${rank.TiLeChietKhau}%): -${giamHang.toLocaleString('vi-VN')}đ`);
      }
    }

    let giamVoucher = 0;
    let remaining = Math.max(0, TongTien - giamHang);
    const today = new Date().toISOString().slice(0, 10);
    const seen = new Set<string>();

    for (const sel of selectedVouchers) {
      const key = `${sel.MaVoucher}#${sel.ID}`;
      if (seen.has(key)) continue;
      seen.add(key);

      const vc = vouchers.find((v) => v.MaVoucher === sel.MaVoucher);
      const owned = voucherCaNhans.find(
        (v) => v.MaVoucher === sel.MaVoucher && v.ID === sel.ID
      );
      if (!vc || !owned || owned.TrangThai !== 'ChuaSuDung') continue;
      if (MaKH && owned.MaNguoiSoHuu !== MaKH) continue;

      if (owned.HanSuDung < today) {
        chiTiet.push(`${vc.MaVoucher} #${sel.ID}: Voucher đã hết hạn (${owned.HanSuDung})`);
        continue;
      }
      if (TongTien < vc.DieuKienApDung) {
        chiTiet.push(`${vc.MaVoucher} #${sel.ID}: Chưa đạt đơn tối thiểu ${vc.DieuKienApDung.toLocaleString('vi-VN')}đ`);
        continue;
      }
      if (remaining <= 0) {
        chiTiet.push(`${vc.MaVoucher} #${sel.ID}: Không áp dụng thêm vì đơn đã được giảm tối đa`);
        continue;
      }

      let rawDisc =
        vc.LoaiUuDai === 'PhanTram'
          ? Math.round((TongTien * vc.GiaTriUuDai) / 100)
          : vc.GiaTriUuDai;
      if (vc.SoTienGiamToiDa > 0 && rawDisc > vc.SoTienGiamToiDa) {
        rawDisc = vc.SoTienGiamToiDa;
      }
      const actualDisc = Math.min(remaining, rawDisc);

      giamVoucher += actualDisc;
      remaining -= actualDisc;
      voucherDiscounts.push({ MaVoucher: sel.MaVoucher, ID: sel.ID, soTienThucGiam: actualDisc });
      chiTiet.push(`${vc.TenVoucher} (#${sel.ID}): -${actualDisc.toLocaleString('vi-VN')}đ`);
    }

    const tongGiam = Math.min(TongTien, giamHang + giamVoucher);
    return { giamHang, giamVoucher, tongGiam, chiTiet, voucherDiscounts };
  };

  const completeDonHang = (
    MaDonHang: string,
    appliedVouchers: { MaVoucher: string; ID: number }[]
  ): DbActionResult => {
    const order = donHangs.find((d) => d.MaDonHang === MaDonHang);
    if (!order) return { ok: false, message: 'Không tìm thấy đơn hàng.' };
    if (order.TrangThaiDon === 'HoanThanh') {
      return { ok: false, message: 'Đơn hàng này đã được thanh toán trước đó.' };
    }
    if (order.TongTien <= 0) return { ok: false, message: 'Đơn hàng chưa có món nào.' };

    const discountInfo = fnTinhTongGiamGiaDonHang(order.MaKH, order.TongTien, appliedVouchers);
    const finalPay = Math.max(0, order.TongTien - discountInfo.tongGiam);
    const earnedPoints = Math.floor(finalPay / 10000); // 10.000đ = 1 điểm
    const today = new Date().toISOString().slice(0, 10);

    // Chỉ đánh dấu các voucher thực sự đủ điều kiện & được áp dụng
    if (discountInfo.voucherDiscounts.length > 0) {
      setVoucherCaNhans((prev) =>
        prev.map((vc) => {
          const applied = discountInfo.voucherDiscounts.find(
            (a) => a.MaVoucher === vc.MaVoucher && a.ID === vc.ID
          );
          if (!applied) return vc;
          return {
            ...vc,
            TrangThai: 'DaSuDung',
            MaDonHang,
            SoTienThucGiam: applied.soTienThucGiam,
          };
        })
      );
    }

    setDonHangs((prev) =>
      prev.map((d) =>
        d.MaDonHang === MaDonHang
          ? {
              ...d,
              TrangThaiDon: 'HoanThanh',
              TrangThaiThanhToan: 'DaThanhToan',
              DiemThuongNhanDuoc: earnedPoints,
              DiemTichLuyNhanDuoc: earnedPoints,
            }
          : d
      )
    );

    let upgradedRanks: HangHoiVien[] = [];
    if (order.MaKH) {
      const kh = khachHangs.find((k) => k.MaKH === order.MaKH);
      const newDiemTichLuy = (kh?.DiemTichLuy ?? 0) + earnedPoints;
      setKhachHangs((prev) =>
        prev.map((k) =>
          k.MaKH === order.MaKH
            ? {
                ...k,
                DiemThuong: k.DiemThuong + earnedPoints,
                DiemTichLuy: k.DiemTichLuy + earnedPoints,
              }
            : k
        )
      );
      upgradedRanks = syncRankForCustomer(order.MaKH, newDiemTichLuy, today);
    }

    const rankUpNote =
      upgradedRanks.length > 0
        ? ` Chúc mừng lên hạng ${upgradedRanks[upgradedRanks.length - 1].TenHang}!`
        : '';

    pushLog(
      'FUNC_2_4',
      'SELECT dbo.fn_TinhTongGiamGiaDonHang + Hoàn tất đơn',
      `Đơn ${MaDonHang}: Tổng ${order.TongTien.toLocaleString('vi-VN')}đ, Giảm ${discountInfo.tongGiam.toLocaleString('vi-VN')}đ, Cộng +${earnedPoints} điểm.${rankUpNote}`
    );
    return {
      ok: true,
      message: `Đặt hàng & thanh toán ${MaDonHang} thành công! Thực trả: ${finalPay.toLocaleString('vi-VN')}đ (+${earnedPoints} điểm).${rankUpNote}`,
    };
  };

  // ==================== MỤC 2.3: Thủ tục đổi điểm & nâng hạng ====================
  const spDoiDiemLayVoucher = (
    MaKH: string,
    MaVoucher: string,
    SoLuongDoi: number
  ): DbActionResult => {
    if (SoLuongDoi <= 0) {
      return { ok: false, message: 'Số lượng đổi phải >= 1.' };
    }
    const kh = khachHangs.find((k) => k.MaKH === MaKH);
    const vc = vouchers.find((v) => v.MaVoucher === MaVoucher);
    if (!kh || !vc) {
      return { ok: false, message: 'Không tìm thấy Khách hàng hoặc Voucher.' };
    }

    const tongDiemCan = vc.SoDiemCanDoi * SoLuongDoi;
    if (kh.DiemThuong < tongDiemCan) {
      pushLog(
        'SP_2_3',
        'EXEC sp_DoiDiemLayVoucher (ERROR)',
        `THROW 50002: ${MaKH} chỉ có ${kh.DiemThuong} điểm, cần ${tongDiemCan} điểm.`
      );
      return {
        ok: false,
        message: `Không đủ điểm thưởng! Cần ${tongDiemCan} điểm nhưng bạn chỉ có ${kh.DiemThuong} điểm.`,
      };
    }

    // Vòng lặp tạo SoLuongDoi voucher cá nhân
    const existingIds = voucherCaNhans
      .filter((v) => v.MaVoucher === MaVoucher)
      .map((v) => v.ID);
    let nextId = existingIds.length > 0 ? Math.max(...existingIds) + 1 : 1;

    const newOwned: VoucherCaNhan[] = [];
    const today = new Date().toISOString().slice(0, 10);
    for (let i = 0; i < SoLuongDoi; i++) {
      newOwned.push({
        MaVoucher,
        ID: nextId++,
        NgayNhan: today,
        HanSuDung: '2026-12-31',
        TrangThai: 'ChuaSuDung',
        MaNguoiSoHuu: MaKH,
        MaDonHang: null,
        SoTienThucGiam: 0,
      });
    }

    setVoucherCaNhans((prev) => [...newOwned, ...prev]);
    setKhachHangs((prev) =>
      prev.map((k) => (k.MaKH === MaKH ? { ...k, DiemThuong: k.DiemThuong - tongDiemCan } : k))
    );

    // Kiểm tra nâng hạng nếu DiemTichLuy đạt mốc mới
    syncRankForCustomer(MaKH, kh.DiemTichLuy, today);

    pushLog(
      'SP_2_3',
      'EXEC sp_DoiDiemLayVoucher',
      `WHILE (1..${SoLuongDoi}): Cấp ${SoLuongDoi}x ${MaVoucher} cho ${MaKH}, trừ ${tongDiemCan} điểm.`
    );
    return {
      ok: true,
      message: `Đổi thành công ${SoLuongDoi}x "${vc.TenVoucher}" (-${tongDiemCan} điểm thưởng)!`,
    };
  };

  return (
    <DbContext.Provider
      value={{
        danhMucs,
        sanPhams,
        chiNhanhs,
        chiNhanhSanPhams,
        khachHangs,
        hangHoiViens,
        thuocHangs,
        donHangs,
        dongDonHangs,
        vouchers,
        voucherCaNhans,
        sqlLogs,
        clearLogs,
        spInsertSanPham,
        spUpdateSanPham,
        spDeleteSanPham,
        setBranchProductStatus,
        createNewOrder,
        addDongDonHang,
        updateDongDonHang,
        deleteDongDonHang,
        completeDonHang,
        spDoiDiemLayVoucher,
        fnTinhTongGiamGiaDonHang,
        getCurrentRank,
      }}
    >
      {children}
    </DbContext.Provider>
  );
}

export function useDb() {
  const ctx = useContext(DbContext);
  if (!ctx) throw new Error('useDb must be used inside DbProvider');
  return ctx;
}
