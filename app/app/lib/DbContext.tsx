'use client';

import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import {
  BaoCaoHoatDongResult,
  ChiNhanh,
  ChiNhanhBaoGomSP,
  ComboBaoGomSP,
  DanhMuc,
  DongDonHang,
  DonHang,
  EligibleVoucher,
  HangHoiVien,
  KhachHang,
  MemberRankSummary,
  NearbyBranchesQuery,
  NearbyBranchesResponse,
  OrderDiscountResult,
  SanPham,
  SanPhamTopping,
  SqlLogEntry,
  ThuocHang,
  Voucher,
  VoucherCaNhan,
} from './types';

export interface DbActionResult<T = unknown> {
  ok: boolean;
  message: string;
  errorNumber?: number | null;
  data?: T;
}

interface DbContextType {
  loading: boolean;
  dbError: string | null;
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
  comboItems: ComboBaoGomSP[];
  productToppings: SanPhamTopping[];
  sqlLogs: SqlLogEntry[];
  clearLogs: () => void;
  refreshData: () => Promise<void>;

  // Mục 2.1: Thủ tục CRUD bảng SanPham (05_procedures.sql)
  spInsertSanPham: (sp: SanPham) => Promise<DbActionResult>;
  spUpdateSanPham: (sp: SanPham & { OldHinhAnh?: string | null }) => Promise<DbActionResult>;
  spDeleteSanPham: (MaSanPham: string, size: string) => Promise<DbActionResult>;

  // Quản lý thực đơn chi nhánh (ChiNhanhBaoGomSP)
  setBranchProductStatus: (
    MaChiNhanh: string,
    MaSanPham: string,
    size: string,
    status: 'ConMon' | 'TamHet' | 'KhongBan'
  ) => Promise<DbActionResult>;

  // Mục 2.2.b: Thao tác trên DongDonHang & DonHang kích hoạt trg_DongDonHang_CapNhatTongTien
  createNewOrder: (
    MaKH: string | null,
    MaChiNhanh: string,
    KenhDatHang: 'TaiQuay' | 'UngDung'
  ) => Promise<DbActionResult<DonHang>>;
  addDongDonHang: (
    MaDonHang: string,
    MaSanPham: string,
    size: string,
    SoLuong: number,
    GhiChu: string
  ) => Promise<DbActionResult>;
  updateDongDonHang: (
    MaDonHang: string,
    STTDong: number,
    SoLuong: number,
    GhiChu: string
  ) => Promise<DbActionResult>;
  deleteDongDonHang: (MaDonHang: string, STTDong: number) => Promise<DbActionResult>;
  completeDonHang: (
    MaDonHang: string,
    appliedVouchers: { MaVoucher: string; ID: number }[]
  ) => Promise<DbActionResult>;

  // Mục 2.3: Thủ tục đổi điểm & báo cáo hoạt động hội viên (07_procedures.sql)
  spDoiDiemLayVoucher: (
    MaKH: string,
    MaVoucher: string,
    SoLuongDoi: number,
    SoNgayHieuLuc?: number
  ) => Promise<DbActionResult>;
  spBaoCaoHoatDongHoiVien: (
    MaKH: string,
    TuNgay: string,
    DenNgay: string
  ) => Promise<DbActionResult<BaoCaoHoatDongResult>>;

  // Mục 2.4: Hàm kiểm tra voucher khả dụng & tính tổng giảm giá (08_functions.sql)
  fetchEligibleVouchers: (MaDonHang: string) => Promise<EligibleVoucher[]>;
  fetchOrderDiscount: (
    MaKH: string | null,
    TongTien: number,
    selectedVouchers: { MaVoucher: string; ID: number }[]
  ) => Promise<OrderDiscountResult>;

  // Truy vấn theo Chỉ mục 1 & 3 + Câu 2 & 5
  fetchMemberDetails: (
    MaKH: string
  ) => Promise<{ members: MemberRankSummary[]; availableCount: number } | null>;
  fetchRecentOrdersByCustomer: (MaKH: string) => Promise<DonHang[]>;

  // Mở rộng Spatial Database & Bản đồ: gọi /api/chi-nhanh/gan-nhat
  findNearbyBranches: (
    query: NearbyBranchesQuery
  ) => Promise<DbActionResult<NearbyBranchesResponse>>;

  // Helper đọc từ state đã nạp từ SQL Server
  getCurrentRank: (MaKH: string) => HangHoiVien;
}

const DEFAULT_RANK: HangHoiVien = {
  MaHang: 'H01',
  TenHang: 'Thành viên',
  DiemTichLuyToiThieu: 0,
  TiLeChietKhau: 0,
};

const DbContext = createContext<DbContextType | undefined>(undefined);

async function parseApiJson<T = unknown>(res: Response): Promise<DbActionResult<T>> {
  try {
    const json = await res.json();
    return {
      ok: Boolean(json.ok) && res.ok,
      message:
        typeof json.message === 'string'
          ? json.message
          : res.ok
          ? 'Thực thi thành công.'
          : `Lỗi máy chủ (${res.status}).`,
      errorNumber: json.errorNumber ?? null,
      data: json.data as T,
    };
  } catch {
    return {
      ok: false,
      message: `Không thể đọc phản hồi từ API (HTTP ${res.status}).`,
    };
  }
}

export function DbProvider({ children }: { children: React.ReactNode }) {
  const [loading, setLoading] = useState<boolean>(true);
  const [dbError, setDbError] = useState<string | null>(null);

  const [danhMucs, setDanhMucs] = useState<DanhMuc[]>([]);
  const [sanPhams, setSanPhams] = useState<SanPham[]>([]);
  const [chiNhanhs, setChiNhanhs] = useState<ChiNhanh[]>([]);
  const [chiNhanhSanPhams, setChiNhanhSanPhams] = useState<ChiNhanhBaoGomSP[]>([]);
  const [khachHangs, setKhachHangs] = useState<KhachHang[]>([]);
  const [hangHoiViens, setHangHoiViens] = useState<HangHoiVien[]>([]);
  const [thuocHangs, setThuocHangs] = useState<ThuocHang[]>([]);
  const [donHangs, setDonHangs] = useState<DonHang[]>([]);
  const [dongDonHangs, setDongDonHangs] = useState<DongDonHang[]>([]);
  const [vouchers, setVouchers] = useState<Voucher[]>([]);
  const [voucherCaNhans, setVoucherCaNhans] = useState<VoucherCaNhan[]>([]);
  const [comboItems, setComboItems] = useState<ComboBaoGomSP[]>([]);
  const [productToppings, setProductToppings] = useState<SanPhamTopping[]>([]);
  const [sqlLogs, setSqlLogs] = useState<SqlLogEntry[]>([]);

  const pushLog = useCallback((type: SqlLogEntry['type'], title: string, detail: string) => {
    const now = new Date();
    const time = now.toTimeString().slice(0, 8);
    setSqlLogs((prev) => [
      { id: `${Date.now()}-${Math.random()}`, timestamp: time, type, title, detail },
      ...prev.slice(0, 19),
    ]);
  }, []);

  const clearLogs = useCallback(() => setSqlLogs([]), []);

  const refreshData = useCallback(async () => {
    try {
      const res = await fetch('/api/bootstrap', { cache: 'no-store' });
      const parsed = await parseApiJson<{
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
        comboItems: ComboBaoGomSP[];
        productToppings: SanPhamTopping[];
      }>(res);

      if (!parsed.ok || !parsed.data) {
        setDbError(parsed.message || 'Không thể kết nối tới SQL Server.');
        return;
      }

      setDanhMucs(parsed.data.danhMucs);
      setSanPhams(parsed.data.sanPhams);
      setChiNhanhs(parsed.data.chiNhanhs);
      setChiNhanhSanPhams(parsed.data.chiNhanhSanPhams);
      setKhachHangs(parsed.data.khachHangs);
      setHangHoiViens(parsed.data.hangHoiViens);
      setThuocHangs(parsed.data.thuocHangs);
      setDonHangs(parsed.data.donHangs);
      setDongDonHangs(parsed.data.dongDonHangs);
      setVouchers(parsed.data.vouchers);
      setVoucherCaNhans(parsed.data.voucherCaNhans);
      setComboItems(parsed.data.comboItems ?? []);
      setProductToppings(parsed.data.productToppings ?? []);
      setDbError(null);
    } catch (err) {
      setDbError(err instanceof Error ? err.message : 'Lỗi kết nối API /api/bootstrap.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    let active = true;
    fetch('/api/bootstrap', { cache: 'no-store' })
      .then((res) =>
        parseApiJson<{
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
          comboItems: ComboBaoGomSP[];
          productToppings: SanPhamTopping[];
        }>(res)
      )
      .then((parsed) => {
        if (!active) return;
        if (!parsed.ok || !parsed.data) {
          setDbError(parsed.message || 'Không thể kết nối tới SQL Server.');
          return;
        }
        setDanhMucs(parsed.data.danhMucs);
        setSanPhams(parsed.data.sanPhams);
        setChiNhanhs(parsed.data.chiNhanhs);
        setChiNhanhSanPhams(parsed.data.chiNhanhSanPhams);
        setKhachHangs(parsed.data.khachHangs);
        setHangHoiViens(parsed.data.hangHoiViens);
        setThuocHangs(parsed.data.thuocHangs);
        setDonHangs(parsed.data.donHangs);
        setDongDonHangs(parsed.data.dongDonHangs);
        setVouchers(parsed.data.vouchers);
        setVoucherCaNhans(parsed.data.voucherCaNhans);
        setComboItems(parsed.data.comboItems ?? []);
        setProductToppings(parsed.data.productToppings ?? []);
        setDbError(null);
      })
      .catch((err) => {
        if (!active) return;
        setDbError(err instanceof Error ? err.message : 'Lỗi kết nối API /api/bootstrap.');
      })
      .finally(() => {
        if (active) setLoading(false);
      });

    return () => {
      active = false;
    };
  }, []);

  const getCurrentRank = useCallback(
    (MaKH: string): HangHoiVien => {
      const ownedIds = thuocHangs.filter((t) => t.MaKH === MaKH).map((t) => t.MaHang);
      const ranks = hangHoiViens
        .filter((h) => ownedIds.includes(h.MaHang))
        .sort((a, b) => b.DiemTichLuyToiThieu - a.DiemTichLuyToiThieu);
      return ranks[0] ?? hangHoiViens[0] ?? DEFAULT_RANK;
    },
    [thuocHangs, hangHoiViens]
  );

  // ==================== MỤC 2.1: CRUD SanPham ====================
  const spInsertSanPham = useCallback(
    async (sp: SanPham): Promise<DbActionResult> => {
      const res = await fetch('/api/san-pham', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(sp),
      });
      const result = await parseApiJson(res);
      pushLog(
        'SP_2_1',
        result.ok ? 'EXEC dbo.sp_InsertSanPham' : 'EXEC dbo.sp_InsertSanPham (ERROR)',
        result.ok
          ? `(${sp.MaSanPham}, ${sp.size}, N'${sp.TenSanPham}', ${sp.MucGiaApDung}, '${sp.LoaiSP}')`
          : result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const spUpdateSanPham = useCallback(
    async (sp: SanPham & { OldHinhAnh?: string | null }): Promise<DbActionResult> => {
      const res = await fetch('/api/san-pham', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(sp),
      });
      const result = await parseApiJson(res);
      pushLog(
        'SP_2_1',
        result.ok ? 'EXEC dbo.sp_UpdateSanPham' : 'EXEC dbo.sp_UpdateSanPham (ERROR)',
        result.ok
          ? `(${sp.MaSanPham}, ${sp.size}) -> Gia=${sp.MucGiaApDung}, GiamThem=${sp.GiaGiamThem}`
          : result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const spDeleteSanPham = useCallback(
    async (MaSanPham: string, size: string): Promise<DbActionResult> => {
      const res = await fetch('/api/san-pham', {
        method: 'DELETE',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ MaSanPham, size }),
      });
      const result = await parseApiJson(res);
      pushLog(
        'SP_2_1',
        result.ok ? 'EXEC dbo.sp_DeleteSanPham' : 'EXEC dbo.sp_DeleteSanPham (BLOCKED)',
        result.ok ? `Đã xóa (${MaSanPham}, ${size})` : result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const setBranchProductStatus = useCallback(
    async (
      MaChiNhanh: string,
      MaSanPham: string,
      size: string,
      status: 'ConMon' | 'TamHet' | 'KhongBan'
    ): Promise<DbActionResult> => {
      const res = await fetch('/api/chi-nhanh-san-pham', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ MaChiNhanh, MaSanPham, size, status }),
      });
      const result = await parseApiJson(res);
      pushLog(
        'SP_2_1',
        'PUT /api/chi-nhanh-san-pham',
        `ChiNhanhBaoGomSP(${MaChiNhanh}, ${MaSanPham}, ${size}) -> ${status}`
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  // ==================== MỤC 2.2.b: Trigger DongDonHang -> DonHang ====================
  const createNewOrder = useCallback(
    async (
      MaKH: string | null,
      MaChiNhanh: string,
      KenhDatHang: 'TaiQuay' | 'UngDung'
    ): Promise<DbActionResult<DonHang>> => {
      const res = await fetch('/api/don-hang', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ MaKH, MaChiNhanh, KenhDatHang }),
      });
      const result = await parseApiJson<DonHang>(res);
      pushLog(
        'TRIGGER_2_2',
        'INSERT dbo.DonHang',
        result.ok && result.data
          ? `Tạo đơn ${result.data.MaDonHang} tại ${MaChiNhanh} (TongTien = 0đ)`
          : result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const addDongDonHang = useCallback(
    async (
      MaDonHang: string,
      MaSanPham: string,
      size: string,
      SoLuong: number,
      GhiChu: string
    ): Promise<DbActionResult> => {
      const res = await fetch(`/api/don-hang/${encodeURIComponent(MaDonHang)}/dong`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ MaSanPham, size, SoLuong, GhiChu }),
      });
      const result = await parseApiJson(res);
      pushLog(
        'TRIGGER_2_2',
        result.ok
          ? 'INSERT DongDonHang -> trg_DongDonHang_CapNhatTongTien'
          : 'TRIGGER 2.2.b (BLOCKED)',
        result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const updateDongDonHang = useCallback(
    async (
      MaDonHang: string,
      STTDong: number,
      SoLuong: number,
      GhiChu: string
    ): Promise<DbActionResult> => {
      const res = await fetch(`/api/don-hang/${encodeURIComponent(MaDonHang)}/dong`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ STTDong, SoLuong, GhiChu }),
      });
      const result = await parseApiJson(res);
      pushLog(
        'TRIGGER_2_2',
        result.ok
          ? 'UPDATE DongDonHang -> trg_DongDonHang_CapNhatTongTien'
          : 'TRIGGER 2.2.b (BLOCKED)',
        result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const deleteDongDonHang = useCallback(
    async (MaDonHang: string, STTDong: number): Promise<DbActionResult> => {
      const res = await fetch(
        `/api/don-hang/${encodeURIComponent(MaDonHang)}/dong?sttDong=${STTDong}`,
        { method: 'DELETE' }
      );
      const result = await parseApiJson(res);
      pushLog(
        'TRIGGER_2_2',
        result.ok
          ? 'DELETE DongDonHang -> trg_DongDonHang_CapNhatTongTien'
          : 'TRIGGER 2.2.b (BLOCKED)',
        result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const completeDonHang = useCallback(
    async (
      MaDonHang: string,
      appliedVouchers: { MaVoucher: string; ID: number }[]
    ): Promise<DbActionResult> => {
      const res = await fetch(`/api/don-hang/${encodeURIComponent(MaDonHang)}/thanh-toan`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ selectedVouchers: appliedVouchers }),
      });
      const result = await parseApiJson(res);
      pushLog(
        'FUNC_2_4',
        result.ok
          ? 'fn_LayVoucherKhaDung + fn_TinhTongGiamGia + Thanh toán'
          : 'Thanh toán đơn (ERROR)',
        result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  // ==================== MỤC 2.3: Thủ tục Hội viên ====================
  const spDoiDiemLayVoucher = useCallback(
    async (
      MaKH: string,
      MaVoucher: string,
      SoLuongDoi: number,
      SoNgayHieuLuc = 30
    ): Promise<DbActionResult> => {
      const res = await fetch('/api/hoi-vien/doi-voucher', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ MaKH, MaVoucher, SoLuongDoi, SoNgayHieuLuc }),
      });
      const result = await parseApiJson(res);
      pushLog(
        'SP_2_3',
        result.ok ? 'EXEC dbo.sp_DoiDiemLayVoucher' : 'EXEC dbo.sp_DoiDiemLayVoucher (ERROR)',
        result.message
      );
      if (result.ok) await refreshData();
      return result;
    },
    [pushLog, refreshData]
  );

  const spBaoCaoHoatDongHoiVien = useCallback(
    async (
      MaKH: string,
      TuNgay: string,
      DenNgay: string
    ): Promise<DbActionResult<BaoCaoHoatDongResult>> => {
      const params = new URLSearchParams({ maKH: MaKH, tuNgay: TuNgay, denNgay: DenNgay });
      const res = await fetch(`/api/hoi-vien/bao-cao?${params.toString()}`, {
        cache: 'no-store',
      });
      const result = await parseApiJson<BaoCaoHoatDongResult>(res);
      pushLog(
        'SP_2_3',
        result.ok
          ? 'EXEC dbo.sp_BaoCaoHoatDongHoiVien'
          : 'EXEC dbo.sp_BaoCaoHoatDongHoiVien (ERROR)',
        result.ok
          ? `${MaKH} (${TuNgay} .. ${DenNgay}): ${result.data?.tongHopKy?.TongSoDonDaThanhToan ?? 0} đơn`
          : result.message
      );
      return result;
    },
    [pushLog]
  );

  // ==================== MỤC 2.4: Hàm tính giảm giá & lọc voucher ====================
  const fetchEligibleVouchers = useCallback(
    async (MaDonHang: string): Promise<EligibleVoucher[]> => {
      const res = await fetch(
        `/api/voucher/kha-dung?maDonHang=${encodeURIComponent(MaDonHang)}`,
        { cache: 'no-store' }
      );
      const parsed = await parseApiJson<EligibleVoucher[]>(res);
      if (parsed.ok && Array.isArray(parsed.data)) {
        pushLog(
          'FUNC_2_4',
          'SELECT * FROM dbo.fn_LayVoucherKhaDungChoDonHang',
          `Đơn ${MaDonHang}: trả về ${parsed.data.length} voucher trong ví`
        );
        return parsed.data;
      }
      return [];
    },
    [pushLog]
  );

  const fetchOrderDiscount = useCallback(
    async (
      MaKH: string | null,
      TongTien: number,
      selectedVouchers: { MaVoucher: string; ID: number }[]
    ): Promise<OrderDiscountResult> => {
      if (TongTien <= 0) {
        return { giamHang: 0, giamVoucher: 0, tongGiam: 0, thanhToan: 0 };
      }
      const res = await fetch('/api/voucher/tinh-giam-gia', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ MaKH, TongTien, selectedVouchers }),
      });
      const parsed = await parseApiJson<OrderDiscountResult>(res);
      if (parsed.ok && parsed.data) {
        pushLog(
          'FUNC_2_4',
          'SELECT dbo.fn_TinhTongGiamGiaDonHang',
          `MaKH=${MaKH ?? 'NULL'}, TongTien=${TongTien.toLocaleString('vi-VN')}đ -> Giam=${parsed.data.tongGiam.toLocaleString('vi-VN')}đ`
        );
        return parsed.data;
      }
      return { giamHang: 0, giamVoucher: 0, tongGiam: 0, thanhToan: TongTien };
    },
    [pushLog]
  );

  const fetchMemberDetails = useCallback(async (MaKH: string) => {
    const res = await fetch(`/api/hoi-vien?maKH=${encodeURIComponent(MaKH)}`, {
      cache: 'no-store',
    });
    try {
      const json = await res.json();
      if (!json.ok) return null;
      return {
        members: (json.data ?? []) as MemberRankSummary[],
        availableCount: Array.isArray(json.voucherKhaDung) ? json.voucherKhaDung.length : 0,
      };
    } catch {
      return null;
    }
  }, []);

  const fetchRecentOrdersByCustomer = useCallback(async (MaKH: string): Promise<DonHang[]> => {
    const res = await fetch(
      `/api/don-hang?mode=recent&maKH=${encodeURIComponent(MaKH)}`,
      { cache: 'no-store' }
    );
    const parsed = await parseApiJson<DonHang[]>(res);
    return parsed.ok && Array.isArray(parsed.data) ? parsed.data : [];
  }, []);

  const findNearbyBranches = useCallback(
    async (query: NearbyBranchesQuery): Promise<DbActionResult<NearbyBranchesResponse>> => {
      const params = new URLSearchParams({
        lat: String(query.lat),
        lng: String(query.lng),
        radiusKm: String(query.radiusKm),
        onlyOpen: query.onlyOpen === false ? '0' : '1',
        onlyOpenNow: query.onlyOpenNow ? '1' : '0',
        showExcluded: query.showExcluded ? '1' : '0',
      });
      if (query.maSanPham && query.size) {
        params.set('maSanPham', query.maSanPham);
        params.set('size', query.size);
      }

      try {
        const res = await fetch(`/api/chi-nhanh/gan-nhat?${params.toString()}`, {
          cache: 'no-store',
        });
        const parsed = await parseApiJson<NearbyBranchesResponse>(res);
        if (parsed.ok && parsed.data) {
          pushLog(
            'SPATIAL_EXT',
            parsed.data.meta.mode === 'mock'
              ? 'EXEC dbo.sp_TimChiNhanhGanNhat [MOCK]'
              : 'EXEC dbo.sp_TimChiNhanhGanNhat',
            `${parsed.data.meta.sql} -> ${parsed.data.meta.totalMatched} phù hợp, ${parsed.data.meta.totalExcluded} bị loại (${parsed.data.meta.elapsedMs}ms)`
          );
        }
        return parsed;
      } catch (err) {
        return {
          ok: false,
          message:
            err instanceof Error
              ? err.message
              : 'Không thể kết nối API tìm chi nhánh gần nhất.',
        };
      }
    },
    [pushLog]
  );

  return (
    <DbContext.Provider
      value={{
        loading,
        dbError,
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
        comboItems,
        productToppings,
        sqlLogs,
        clearLogs,
        refreshData,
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
        spBaoCaoHoatDongHoiVien,
        fetchEligibleVouchers,
        fetchOrderDiscount,
        fetchMemberDetails,
        fetchRecentOrdersByCustomer,
        findNearbyBranches,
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
