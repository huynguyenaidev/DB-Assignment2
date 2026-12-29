'use client';

import { Suspense, useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'next/navigation';
import {
  ArrowRight,
  CakeSlice,
  Candy,
  Citrus,
  Coffee,
  CupSoda,
  Gift,
  Heart,
  LayoutGrid,
  Minus,
  Plus,
  Search,
  ShoppingBag,
  Sparkles,
  X,
} from 'lucide-react';
import { useDb } from '../lib/DbContext';
import { DonHang, EligibleVoucher, OrderDiscountResult, SanPham } from '../lib/types';
import ProductImage from '../components/ProductImage';

function CategoryIcon({ maDanhMuc, className = 'h-6 w-6' }: { maDanhMuc: string; className?: string }) {
  switch (maDanhMuc) {
    case 'ALL':
      return <Sparkles className={className} />;
    case 'DM01':
      return <Coffee className={className} />;
    case 'DM02':
      return <Citrus className={className} />;
    case 'DM03':
      return <CupSoda className={className} />;
    case 'DM04':
      return <CakeSlice className={className} />;
    case 'DM05':
      return <Candy className={className} />;
    case 'DM06':
      return <Gift className={className} />;
    default:
      return <Coffee className={className} />;
  }
}

const QUICK_NOTES = ['Ít đá', 'Không đá', 'Ít ngọt', 'Nhiều sữa'];
const SIZE_ORDER: Record<string, number> = { S: 1, M: 2, L: 3, Standard: 4 };

function DatHangContent() {
  const searchParams = useSearchParams();
  const initialChiNhanh = searchParams.get('chiNhanh')?.trim() || 'CN01';

  const {
    loading,
    dbError,
    chiNhanhs,
    chiNhanhSanPhams,
    danhMucs,
    sanPhams,
    khachHangs,
    hangHoiViens,
    thuocHangs,
    donHangs,
    dongDonHangs,
    vouchers,
    voucherCaNhans,
    comboItems,
    productToppings,
    createNewOrder,
    addDongDonHang,
    updateDongDonHang,
    deleteDongDonHang,
    completeDonHang,
    fetchEligibleVouchers,
    fetchOrderDiscount,
    fetchRecentOrdersByCustomer,
    getCurrentRank,
  } = useDb();

  const [selectedKh, setSelectedKh] = useState('KH01');
  const [selectedCn, setSelectedCn] = useState(initialChiNhanh);
  const [filterDm, setFilterDm] = useState('ALL');
  const [showSearch, setShowSearch] = useState(false);
  const [searchText, setSearchText] = useState('');
  const [onlyFavorites, setOnlyFavorites] = useState(false);
  const [favorites, setFavorites] = useState<string[]>(['SP01', 'SP02']);

  // Modal tùy biến món (giống bước bấm vào món / nút + trên app The Coffee House)
  const [customizingMaSp, setCustomizingMaSp] = useState<string | null>(null);
  const [chosenSize, setChosenSize] = useState<string>('M');
  const [chosenQty, setChosenQty] = useState<number>(1);
  const [chosenNote, setChosenNote] = useState<string>('');
  const [chosenToppings, setChosenToppings] = useState<
    { MaTopping: string; SizeTopping: string }[]
  >([]);

  // Đơn hàng & giỏ hàng
  const [activeOrderId, setActiveOrderId] = useState<string | null>(null);
  const [recentOrders, setRecentOrders] = useState<DonHang[]>([]);
  const [cartOpen, setCartOpen] = useState(false);
  const [selectedVouchers, setSelectedVouchers] = useState<{ MaVoucher: string; ID: number }[]>([]);
  const [eligibleVouchers, setEligibleVouchers] = useState<EligibleVoucher[]>([]);
  const [discountSummary, setDiscountSummary] = useState<OrderDiscountResult>({
    giamHang: 0,
    giamVoucher: 0,
    tongGiam: 0,
    thanhToan: 0,
  });
  const [busy, setBusy] = useState(false);
  const [feedback, setFeedback] = useState<{ ok: boolean; text: string } | null>(null);

  const activeOrder = useMemo(
    () => donHangs.find((d) => d.MaDonHang === activeOrderId) ?? null,
    [donHangs, activeOrderId]
  );

  const activeLines = useMemo(
    () => (activeOrder ? dongDonHangs.filter((l) => l.MaDonHang === activeOrder.MaDonHang) : []),
    [dongDonHangs, activeOrder]
  );

  const totalItemsInCart = useMemo(
    () => activeLines.reduce((sum, l) => sum + l.SoLuong, 0),
    [activeLines]
  );

  const isOrderCompleted = Boolean(
    activeOrder &&
      (activeOrder.TrangThaiDon === 'HoanThanh' || activeOrder.TrangThaiThanhToan === 'DaThanhToan')
  );

  const usedOrderVouchers = useMemo(() => {
    if (!activeOrder) return [];
    return voucherCaNhans.filter(
      (v) => v.MaDonHang === activeOrder.MaDonHang && v.TrangThai === 'DaSuDung'
    );
  }, [activeOrder, voucherCaNhans]);

  const orderKh = activeOrder?.MaKH ?? selectedKh;
  const currentRank = useMemo(() => {
    if (isOrderCompleted && activeOrder?.MaKH) {
      const orderDate = String(activeOrder.ThoiGianDat ?? '').slice(0, 10);
      const ownedAtTime = thuocHangs
        .filter((t) => t.MaKH === activeOrder.MaKH && t.ThoiDiemLenHang <= orderDate)
        .map((t) => t.MaHang);
      const ranksAtTime = hangHoiViens
        .filter((h) => ownedAtTime.includes(h.MaHang))
        .sort((a, b) => b.DiemTichLuyToiThieu - a.DiemTichLuyToiThieu);
      if (ranksAtTime[0]) return ranksAtTime[0];
    }
    return getCurrentRank(orderKh);
  }, [isOrderCompleted, activeOrder, thuocHangs, hangHoiViens, getCurrentRank, orderKh]);

  // Chỉ mục 3 (IX_DonHang_MaKH_ThoiGianDat): tải lịch sử đơn gần nhất của khách đang chọn
  useEffect(() => {
    if (!selectedKh || loading) return;
    let cancelled = false;
    void fetchRecentOrdersByCustomer(selectedKh).then((rows) => {
      if (!cancelled) setRecentOrders(rows);
    });
    return () => {
      cancelled = true;
    };
  }, [selectedKh, donHangs, loading, fetchRecentOrdersByCustomer]);

  const canQueryVouchers = Boolean(
    activeOrder && !isOrderCompleted && activeOrder.TongTien > 0
  );

  // Hàm 2.4.b (dbo.fn_LayVoucherKhaDungChoDonHang): lọc voucher từ ví theo đơn hàng đang mở
  useEffect(() => {
    if (!canQueryVouchers || !activeOrder) return;
    let cancelled = false;
    void fetchEligibleVouchers(activeOrder.MaDonHang).then((rows) => {
      if (!cancelled) setEligibleVouchers(rows);
    });
    return () => {
      cancelled = true;
    };
  }, [canQueryVouchers, activeOrder, activeLines.length, fetchEligibleVouchers]);

  const displayedEligibleVouchers = useMemo(
    () => (canQueryVouchers ? eligibleVouchers : []),
    [canQueryVouchers, eligibleVouchers]
  );

  const effectiveSelectedVouchers = useMemo(() => {
    if (!activeOrder) return [];
    return selectedVouchers.filter((sel) =>
      displayedEligibleVouchers.some(
        (v) => v.MaVoucher === sel.MaVoucher && v.ID === sel.ID && v.CoTheApDung
      )
    );
  }, [activeOrder, selectedVouchers, displayedEligibleVouchers]);

  // Hàm 2.4.a (dbo.fn_TinhTongGiamGiaDonHang): tính tổng giảm giá trực tiếp từ SQL Server cho đơn đang mở
  useEffect(() => {
    if (!activeOrder || isOrderCompleted || activeOrder.TongTien <= 0) return;
    let cancelled = false;
    void fetchOrderDiscount(
      activeOrder.MaKH,
      activeOrder.TongTien,
      effectiveSelectedVouchers
    ).then((summary) => {
      if (!cancelled) setDiscountSummary(summary);
    });
    return () => {
      cancelled = true;
    };
  }, [activeOrder, isOrderCompleted, effectiveSelectedVouchers, fetchOrderDiscount]);

  const displayedDiscount = useMemo<OrderDiscountResult>(() => {
    if (!activeOrder || activeOrder.TongTien <= 0) {
      return { giamHang: 0, giamVoucher: 0, tongGiam: 0, thanhToan: 0 };
    }
    if (isOrderCompleted) {
      const giamHang = activeOrder.MaKH
        ? Math.round((activeOrder.TongTien * currentRank.TiLeChietKhau) / 100)
        : 0;
      const giamVoucher = usedOrderVouchers.reduce(
        (sum, v) => sum + Number(v.SoTienThucGiam ?? 0),
        0
      );
      const tongGiam = Math.min(activeOrder.TongTien, giamHang + giamVoucher);
      return {
        giamHang,
        giamVoucher,
        tongGiam,
        thanhToan: Math.max(0, activeOrder.TongTien - tongGiam),
      };
    }
    return discountSummary;
  }, [activeOrder, isOrderCompleted, currentRank, usedOrderVouchers, discountSummary]);

  // Gom sản phẩm theo MaSanPham & lọc theo ChiNhanhBaoGomSP của chi nhánh đang chọn
  const groupedProducts = useMemo(() => {
    const map = new Map<string, (SanPham & { branchStatus: 'ConMon' | 'TamHet' })[]>();
    for (const sp of sanPhams) {
      const cnEntry = chiNhanhSanPhams.find(
        (c) => c.MaChiNhanh === selectedCn && c.MaSanPham === sp.MaSanPham && c.size === sp.size
      );
      if (!cnEntry) continue; // Chi nhánh này không mở bán (MaSanPham, size) này
      const list = map.get(sp.MaSanPham) ?? [];
      list.push({ ...sp, branchStatus: cnEntry.TrangThai });
      map.set(sp.MaSanPham, list);
    }
    return Array.from(map.entries()).map(([ma, rawVariants]) => {
      const variants = [...rawVariants].sort(
        (a, b) => (SIZE_ORDER[a.size] ?? 99) - (SIZE_ORDER[b.size] ?? 99)
      );
      return {
        MaSanPham: ma,
        primary: variants[0],
        variants,
        allOutOfStock: variants.every((v) => v.branchStatus === 'TamHet'),
      };
    });
  }, [sanPhams, chiNhanhSanPhams, selectedCn]);

  const filteredGroups = useMemo(() => {
    const q = searchText.trim().toLowerCase();
    return groupedProducts.filter(({ MaSanPham, primary }) => {
      if (filterDm === 'FEATURED') {
        const nhan = primary.Nhan.toLowerCase();
        if (!nhan.includes('mới') && !nhan.includes('bán chạy')) return false;
      } else if (filterDm !== 'ALL' && primary.MaDanhMuc !== filterDm) {
        return false;
      }
      if (onlyFavorites && !favorites.includes(MaSanPham)) return false;
      if (
        q &&
        !primary.TenSanPham.toLowerCase().includes(q) &&
        !primary.MaSanPham.toLowerCase().includes(q)
      ) {
        return false;
      }
      return true;
    });
  }, [groupedProducts, filterDm, onlyFavorites, favorites, searchText]);

  const customizingGroup = useMemo(
    () => groupedProducts.find((g) => g.MaSanPham === customizingMaSp) ?? null,
    [groupedProducts, customizingMaSp]
  );

  const selectedVariant = useMemo(() => {
    if (!customizingGroup) return null;
    return (
      customizingGroup.variants.find((v) => v.size === chosenSize) ??
      customizingGroup.variants[0]
    );
  }, [customizingGroup, chosenSize]);

  const selectedComboDetails = useMemo(() => {
    if (!selectedVariant || selectedVariant.LoaiSP !== 'Combo') return [];
    return comboItems
      .filter(
        (c) => c.MaCombo === selectedVariant.MaSanPham && c.sizeCombo === selectedVariant.size
      )
      .map((c) => {
        const sp = sanPhams.find(
          (item) => item.MaSanPham === c.MaSanPham && item.size === c.sizeSanPham
        );
        return {
          ...c,
          TenSanPham: sp?.TenSanPham ?? c.MaSanPham,
        };
      });
  }, [selectedVariant, comboItems, sanPhams]);

  const suggestedToppings = useMemo(() => {
    if (!selectedVariant) return [];
    return productToppings
      .filter(
        (pt) => pt.MaSanPham === selectedVariant.MaSanPham && pt.size === selectedVariant.size
      )
      .map((pt) => {
        const sp = sanPhams.find(
          (item) => item.MaSanPham === pt.MaTopping && item.size === pt.SizeTopping
        );
        const branchEntry = chiNhanhSanPhams.find(
          (c) =>
            c.MaChiNhanh === selectedCn &&
            c.MaSanPham === pt.MaTopping &&
            c.size === pt.SizeTopping
        );
        const branchStatus: 'ConMon' | 'TamHet' | 'KhongBan' = branchEntry
          ? branchEntry.TrangThai
          : 'KhongBan';
        const price = sp ? Math.max(0, sp.MucGiaApDung - sp.GiaGiamThem) : 0;
        return {
          MaTopping: pt.MaTopping,
          SizeTopping: pt.SizeTopping,
          TenSanPham: sp?.TenSanPham ?? pt.MaTopping,
          TrongLuong: sp?.TrongLuong ?? null,
          price,
          branchStatus,
        };
      });
  }, [selectedVariant, productToppings, sanPhams, chiNhanhSanPhams, selectedCn]);

  const selectedToppingsUnitPrice = useMemo(() => {
    return chosenToppings.reduce((sum, sel) => {
      const match = suggestedToppings.find(
        (t) =>
          t.MaTopping === sel.MaTopping &&
          t.SizeTopping === sel.SizeTopping &&
          t.branchStatus === 'ConMon'
      );
      return sum + (match?.price ?? 0);
    }, 0);
  }, [chosenToppings, suggestedToppings]);

  const toggleSuggestedTopping = (MaTopping: string, SizeTopping: string) => {
    setChosenToppings((prev) => {
      const exists = prev.some(
        (t) => t.MaTopping === MaTopping && t.SizeTopping === SizeTopping
      );
      if (exists) {
        return prev.filter(
          (t) => !(t.MaTopping === MaTopping && t.SizeTopping === SizeTopping)
        );
      }
      return [...prev, { MaTopping, SizeTopping }];
    });
  };

  const openCustomize = (maSp: string) => {
    const grp = groupedProducts.find((g) => g.MaSanPham === maSp);
    if (!grp || grp.allOutOfStock) return;
    const firstAvailable = grp.variants.find((v) => v.branchStatus === 'ConMon') ?? grp.variants[0];
    setCustomizingMaSp(maSp);
    setChosenSize(firstAvailable.size);
    setChosenQty(1);
    setChosenNote('');
    setChosenToppings([]);
  };

  const handleConfirmAdd = async () => {
    if (!selectedVariant || busy) return;
    setBusy(true);
    try {
      let orderId = activeOrderId;
      const existing = donHangs.find((d) => d.MaDonHang === orderId);
      if (!orderId || !existing || existing.TrangThaiDon === 'HoanThanh') {
        const created = await createNewOrder(selectedKh, selectedCn, 'UngDung');
        if (!created.ok || !created.data) {
          setFeedback({ ok: false, text: created.message });
          return;
        }
        orderId = created.data.MaDonHang;
        setActiveOrderId(orderId);
        setSelectedVouchers([]);
      }
      const res = await addDongDonHang(
        orderId,
        selectedVariant.MaSanPham,
        selectedVariant.size,
        chosenQty,
        chosenNote.trim()
      );
      if (!res.ok) {
        setFeedback({ ok: false, text: res.message });
        return;
      }

      const validToppings = chosenToppings.filter((sel) =>
        suggestedToppings.some(
          (t) =>
            t.MaTopping === sel.MaTopping &&
            t.SizeTopping === sel.SizeTopping &&
            t.branchStatus === 'ConMon'
        )
      );

      let lastMessage = res.message;
      for (const topping of validToppings) {
        const tpRes = await addDongDonHang(
          orderId,
          topping.MaTopping,
          topping.SizeTopping,
          chosenQty,
          `Topping kèm ${selectedVariant.TenSanPham} (${selectedVariant.size})`
        );
        if (!tpRes.ok) {
          setFeedback({ ok: false, text: tpRes.message });
          return;
        }
        lastMessage = tpRes.message;
      }

      setFeedback({ ok: true, text: lastMessage });
      setCustomizingMaSp(null);
      setChosenToppings([]);
    } finally {
      setBusy(false);
    }
  };

  const toggleFavorite = (maSp: string) => {
    setFavorites((prev) =>
      prev.includes(maSp) ? prev.filter((id) => id !== maSp) : [...prev, maSp]
    );
  };

  const toggleVoucher = (MaVoucher: string, ID: number) => {
    setSelectedVouchers((prev) => {
      const exists = prev.some((v) => v.MaVoucher === MaVoucher && v.ID === ID);
      if (exists) return prev.filter((v) => !(v.MaVoucher === MaVoucher && v.ID === ID));
      return [...prev, { MaVoucher, ID }];
    });
  };

  const handleUpdateLine = async (
    MaDonHang: string,
    STTDong: number,
    SoLuong: number,
    GhiChu: string
  ) => {
    if (busy) return;
    setBusy(true);
    try {
      const res = await updateDongDonHang(MaDonHang, STTDong, SoLuong, GhiChu);
      setFeedback({ ok: res.ok, text: res.message });
    } finally {
      setBusy(false);
    }
  };

  const handleDeleteLine = async (MaDonHang: string, STTDong: number) => {
    if (busy) return;
    setBusy(true);
    try {
      const res = await deleteDongDonHang(MaDonHang, STTDong);
      setFeedback({ ok: res.ok, text: res.message });
    } finally {
      setBusy(false);
    }
  };

  const handleComplete = async () => {
    if (!activeOrder || activeOrder.TrangThaiDon === 'HoanThanh' || busy) return;
    setBusy(true);
    try {
      const res = await completeDonHang(activeOrder.MaDonHang, effectiveSelectedVouchers);
      setFeedback({ ok: res.ok, text: res.message });
      if (res.ok) {
        setSelectedVouchers([]);
      }
    } finally {
      setBusy(false);
    }
  };

  const getProductName = (ma: string, size: string) =>
    sanPhams.find((s) => s.MaSanPham === ma && s.size === size)?.TenSanPham ?? ma;

  const currentCategoryTitle = onlyFavorites
    ? 'Món Yêu Thích'
    : filterDm === 'ALL'
    ? 'Tất cả món'
    : filterDm === 'FEATURED'
    ? 'Món Mới Phải Thử'
    : danhMucs.find((d) => d.MaDanhMuc === filterDm)?.TenDanhMuc ?? 'Thực đơn';

  const currentCategoryDesc =
    !onlyFavorites && filterDm !== 'ALL' && filterDm !== 'FEATURED'
      ? danhMucs.find((d) => d.MaDanhMuc === filterDm)?.MoTa ?? ''
      : '';

  return (
    <div className="mx-auto max-w-4xl space-y-5 pb-24">
      {/* Thanh chọn chi nhánh & khách hàng đặt đơn */}
      <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-orange-100 bg-orange-50/70 px-4 py-3">
        <div className="flex flex-wrap items-center gap-2 text-xs">
          <span className="font-semibold text-amber-900">Chi nhánh:</span>
          <select
            value={selectedCn}
            onChange={(e) => {
              setSelectedCn(e.target.value);
              setActiveOrderId(null);
              setSelectedVouchers([]);
              setCartOpen(false);
            }}
            className="rounded-lg border border-orange-200 bg-white px-2.5 py-1.5 font-medium text-stone-800"
          >
            {chiNhanhs.map((cn) => (
              <option key={cn.MaChiNhanh} value={cn.MaChiNhanh}>
                {cn.TenChiNhanh}
              </option>
            ))}
          </select>
        </div>

        <div className="flex items-center gap-2 text-xs">
          <span className="font-semibold text-amber-900">Khách hàng:</span>
          <select
            value={selectedKh}
            onChange={(e) => {
              setSelectedKh(e.target.value);
              setActiveOrderId(null);
              setSelectedVouchers([]);
              setCartOpen(false);
            }}
            className="rounded-lg border border-orange-200 bg-white px-2.5 py-1.5 font-medium text-stone-800"
          >
            {khachHangs.map((kh) => (
              <option key={kh.MaKH} value={kh.MaKH}>
                {kh.Ho} {kh.Ten} • {kh.DiemThuong} điểm
              </option>
            ))}
          </select>
        </div>

        <div className="flex flex-wrap items-center gap-2 text-xs">
          <span className="font-semibold text-amber-900">Đơn hàng:</span>
          <select
            value={activeOrderId ?? ''}
            onChange={(e) => {
              const nextId = e.target.value || null;
              setActiveOrderId(nextId);
              setSelectedVouchers([]);
              if (nextId) {
                const found = donHangs.find((d) => d.MaDonHang === nextId);
                if (found) setSelectedCn(found.MaChiNhanh);
              }
            }}
            className="rounded-lg border border-orange-200 bg-white px-2.5 py-1.5 font-medium text-stone-800"
          >
            <option value="">+ Đơn mới (tự tạo khi thêm món)</option>
            {recentOrders.map((dh) => (
              <option key={dh.MaDonHang} value={dh.MaDonHang}>
                {dh.MaDonHang} • {dh.TrangThaiDon} • {Number(dh.TongTien).toLocaleString('vi-VN')}đ
              </option>
            ))}
          </select>
        </div>
      </div>

      {dbError && (
        <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-sm font-medium text-rose-800">
          Lỗi kết nối SQL Server: {dbError}
        </div>
      )}

      {/* Header giống app: Danh mục v | Search + Heart */}
      <div className="rounded-2xl border border-stone-200 bg-white p-4 shadow-2xs sm:p-5">
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <span className="flex h-8 w-8 items-center justify-center rounded-full bg-orange-50 text-amber-600">
              <LayoutGrid className="h-4 w-4" />
            </span>
            <select
              value={filterDm}
              onChange={(e) => setFilterDm(e.target.value)}
              className="bg-transparent text-base font-bold text-stone-900 focus:outline-none"
            >
              <option value="ALL">Tất cả món</option>
              <option value="FEATURED">Món Mới Phải Thử</option>
              {danhMucs.map((dm) => (
                <option key={dm.MaDanhMuc} value={dm.MaDanhMuc}>
                  {dm.TenDanhMuc}
                </option>
              ))}
            </select>
          </div>

          <div className="flex items-center gap-2">
            <button
              onClick={() => setShowSearch((v) => !v)}
              title="Tìm kiếm món"
              className={`flex h-9 w-9 items-center justify-center rounded-full border transition ${
                showSearch
                  ? 'border-amber-500 bg-amber-50 text-amber-700'
                  : 'border-stone-200 text-stone-600 hover:bg-stone-50'
              }`}
            >
              <Search className="h-4 w-4" />
            </button>
            <button
              onClick={() => setOnlyFavorites((v) => !v)}
              title="Món yêu thích"
              className={`flex h-9 w-9 items-center justify-center rounded-full border transition ${
                onlyFavorites
                  ? 'border-rose-300 bg-rose-50 text-rose-600'
                  : 'border-stone-200 text-stone-600 hover:bg-stone-50'
              }`}
            >
              <Heart className={`h-4 w-4 ${onlyFavorites ? 'fill-rose-500' : ''}`} />
            </button>
            <button
              onClick={() => setCartOpen(true)}
              title="Mở giỏ hàng"
              className="relative flex h-9 items-center gap-1.5 rounded-full border border-amber-200 bg-orange-50 px-3 text-xs font-semibold text-amber-800 transition hover:bg-orange-100"
            >
              <ShoppingBag className="h-4 w-4" />
              <span>Giỏ hàng</span>
              {totalItemsInCart > 0 && (
                <span className="flex h-5 min-w-5 items-center justify-center rounded-full bg-amber-600 px-1 text-[11px] font-bold text-white">
                  {totalItemsInCart}
                </span>
              )}
            </button>
          </div>
        </div>

        {showSearch && (
          <div className="mt-3">
            <input
              type="text"
              value={searchText}
              onChange={(e) => setSearchText(e.target.value)}
              placeholder="Tìm tên thức uống, bánh ngọt, combo..."
              className="w-full rounded-xl border border-stone-200 bg-stone-50 px-3.5 py-2 text-sm focus:border-amber-600 focus:bg-white focus:outline-none"
            />
          </div>
        )}

        {/* Lưới danh mục tròn giống The Coffee House */}
        <div className="mt-4 grid grid-cols-4 gap-3 sm:grid-cols-8">
          <button
            onClick={() => {
              setFilterDm('ALL');
              setOnlyFavorites(false);
            }}
            className="flex flex-col items-center gap-1.5 text-center"
          >
            <div
              className={`flex h-14 w-14 items-center justify-center rounded-full text-amber-700 transition ${
                filterDm === 'ALL' && !onlyFavorites
                  ? 'bg-amber-500/15 ring-2 ring-amber-500'
                  : 'bg-orange-50 hover:bg-orange-100'
              }`}
            >
              <LayoutGrid className="h-6 w-6" />
            </div>
            <span className="text-xs font-medium text-stone-700 leading-tight">
              Tất cả món
            </span>
          </button>

          <button
            onClick={() => {
              setFilterDm('FEATURED');
              setOnlyFavorites(false);
            }}
            className="flex flex-col items-center gap-1.5 text-center"
          >
            <div
              className={`flex h-14 w-14 items-center justify-center rounded-full text-amber-700 transition ${
                filterDm === 'FEATURED' && !onlyFavorites
                  ? 'bg-amber-500/15 ring-2 ring-amber-500'
                  : 'bg-orange-50 hover:bg-orange-100'
              }`}
            >
              <CategoryIcon maDanhMuc="ALL" className="h-6 w-6" />
            </div>
            <span className="text-xs font-medium text-stone-700 leading-tight">
              Món Mới Phải Thử
            </span>
          </button>

          {danhMucs.map((dm) => {
            const active = filterDm === dm.MaDanhMuc;
            return (
              <button
                key={dm.MaDanhMuc}
                onClick={() => {
                  setFilterDm(dm.MaDanhMuc);
                  setOnlyFavorites(false);
                }}
                className="flex flex-col items-center gap-1.5 text-center"
              >
                <div
                  className={`flex h-14 w-14 items-center justify-center rounded-full text-amber-700 transition ${
                    active
                      ? 'bg-amber-500/15 ring-2 ring-amber-500'
                      : 'bg-orange-50 hover:bg-orange-100'
                  }`}
                >
                  <CategoryIcon maDanhMuc={dm.MaDanhMuc} className="h-6 w-6" />
                </div>
                <span className="text-xs font-medium text-stone-700 leading-tight">
                  {dm.TenDanhMuc}
                </span>
              </button>
            );
          })}
        </div>

        {/* Thanh indicator nhỏ ở dưới danh mục */}
        <div className="mt-4 flex justify-center gap-1.5">
          <span className="h-1 w-6 rounded-full bg-amber-600" />
          <span className="h-1 w-3 rounded-full bg-stone-200" />
        </div>
      </div>

      {feedback && (
        <div
          className={`flex items-center justify-between rounded-xl border px-4 py-2.5 text-sm font-medium ${
            feedback.ok
              ? 'border-emerald-200 bg-emerald-50 text-emerald-800'
              : 'border-rose-200 bg-rose-50 text-rose-800'
          }`}
        >
          <span>{feedback.text}</span>
          <button onClick={() => setFeedback(null)} className="text-xs underline">
            Ẩn
          </button>
        </div>
      )}

      {/* Danh sách món kiểu ngang (ảnh tròn trái - tên & giá giữa - nút + cam phải) */}
      <section className="space-y-3">
        <div className="px-1">
          <h2 className="text-lg font-bold text-stone-900">{currentCategoryTitle}</h2>
          {currentCategoryDesc && (
            <p className="text-xs text-stone-500">{currentCategoryDesc}</p>
          )}
        </div>

        <div className="divide-y divide-stone-100 overflow-hidden rounded-2xl border border-stone-200 bg-white shadow-2xs">
          {filteredGroups.map(({ MaSanPham, primary, variants, allOutOfStock }) => {
            const cheapestVariant = variants.reduce((best, cur) =>
              Math.max(0, cur.MucGiaApDung - cur.GiaGiamThem) <
              Math.max(0, best.MucGiaApDung - best.GiaGiamThem)
                ? cur
                : best
            );
            const minPrice = Math.max(
              0,
              cheapestVariant.MucGiaApDung - cheapestVariant.GiaGiamThem
            );
            const hasDiscount = cheapestVariant.GiaGiamThem > 0;
            const isFav = favorites.includes(MaSanPham);
            const thumbUrl = cheapestVariant.HinhAnh ?? primary.HinhAnh;

            const quickSpec =
              primary.LoaiSP === 'DoUong'
                ? variants
                    .map((v) => (v.DungTich ? `${v.DungTich}ml` : null))
                    .filter(Boolean)
                    .join(' / ')
                : primary.LoaiSP === 'DoAn'
                ? primary.DinhLuong
                  ? `${primary.DinhLuong}g${primary.HanSuDung ? ` • HSD ${primary.HanSuDung}` : ''}`
                  : ''
                : primary.LoaiSP === 'Topping'
                ? primary.TrongLuong
                  ? `${primary.TrongLuong}g`
                  : ''
                : primary.LoaiSP === 'Combo'
                ? (() => {
                    const items = comboItems.filter(
                      (c) => c.MaCombo === primary.MaSanPham && c.sizeCombo === primary.size
                    );
                    return items.length > 0 ? `Gồm ${items.length} thành phần` : '';
                  })()
                : '';

            return (
              <div
                key={MaSanPham}
                onClick={() => !allOutOfStock && openCustomize(MaSanPham)}
                className={`flex items-center gap-4 p-4 transition ${
                  allOutOfStock
                    ? 'cursor-not-allowed bg-stone-50/70 opacity-60'
                    : 'cursor-pointer hover:bg-orange-50/40'
                }`}
              >
                {/* Thumbnail tròn ảnh sản phẩm (fallback về icon danh mục) */}
                <div className="relative h-20 w-20 shrink-0">
                  <div className="flex h-20 w-20 items-center justify-center overflow-hidden rounded-full bg-orange-50 text-amber-700 ring-1 ring-orange-100">
                    <ProductImage
                      src={thumbUrl}
                      alt={primary.TenSanPham}
                      className="h-full w-full object-cover"
                      fallback={<CategoryIcon maDanhMuc={primary.MaDanhMuc} className="h-9 w-9" />}
                    />
                  </div>
                  {allOutOfStock ? (
                    <span className="absolute -top-1 left-0 rounded-full bg-stone-600 px-2 py-0.5 text-[10px] font-bold text-white shadow-2xs">
                      Tạm hết
                    </span>
                  ) : (
                    primary.Nhan && (
                      <span className="absolute -top-1 left-0 rounded-full bg-amber-600 px-2 py-0.5 text-[10px] font-bold text-white shadow-2xs">
                        {primary.Nhan}
                      </span>
                    )
                  )}
                </div>

                {/* Tên món + Thông số + Giá */}
                <div className="min-w-0 flex-1">
                  <div className="flex items-center gap-2">
                    <h3 className="truncate text-base font-bold text-stone-900">
                      {primary.TenSanPham}
                    </h3>
                    <button
                      type="button"
                      onClick={(e) => {
                        e.stopPropagation();
                        toggleFavorite(MaSanPham);
                      }}
                      className={`transition ${isFav ? 'text-rose-500' : 'text-stone-300 hover:text-rose-400'}`}
                      title="Yêu thích"
                    >
                      <Heart className={`h-4 w-4 ${isFav ? 'fill-rose-500' : ''}`} />
                    </button>
                  </div>
                  {quickSpec && (
                    <div className="mt-0.5 text-xs text-stone-500">{quickSpec}</div>
                  )}
                  <div className="mt-1 flex items-baseline gap-2">
                    <span className="text-sm font-semibold text-stone-800">
                      {minPrice.toLocaleString('vi-VN')}đ
                    </span>
                    {hasDiscount && (
                      <span className="text-xs text-stone-400 line-through">
                        {cheapestVariant.MucGiaApDung.toLocaleString('vi-VN')}đ
                      </span>
                    )}
                    {variants.length > 1 && (
                      <span className="text-[11px] text-stone-400">
                        ({variants.map((v) => v.size).join(' / ')})
                      </span>
                    )}
                  </div>
                </div>

                {/* Nút + tròn màu cam */}
                <button
                  type="button"
                  disabled={allOutOfStock}
                  onClick={(e) => {
                    e.stopPropagation();
                    openCustomize(MaSanPham);
                  }}
                  className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-full text-white shadow-sm transition ${
                    allOutOfStock
                      ? 'cursor-not-allowed bg-stone-300'
                      : 'bg-amber-600 hover:bg-amber-700'
                  }`}
                  aria-label={`Thêm ${primary.TenSanPham}`}
                >
                  <Plus className="h-5 w-5" />
                </button>
              </div>
            );
          })}

          {filteredGroups.length === 0 && (
            <div className="py-10 text-center text-sm text-stone-500">
              {loading ? 'Đang tải thực đơn từ SQL Server...' : 'Không tìm thấy món nào phù hợp.'}
            </div>
          )}
        </div>
      </section>

      {/* Thanh giỏ hàng nổi phía dưới */}
      {activeOrder && activeLines.length > 0 && (
        <div className="fixed bottom-4 left-1/2 z-30 w-[94vw] max-w-3xl -translate-x-1/2">
          <button
            onClick={() => setCartOpen(true)}
            className="flex w-full items-center justify-between rounded-2xl bg-amber-800 px-5 py-3.5 text-white shadow-xl transition hover:bg-amber-900"
          >
            <div className="flex items-center gap-3">
              <span className="flex h-8 w-8 items-center justify-center rounded-full bg-white/20 text-xs font-bold">
                <ShoppingBag className="h-4 w-4" />
              </span>
              <div className="text-left">
                <div className="text-sm font-bold">
                  Giỏ hàng •{' '}
                  {activeOrder.TrangThaiDon === 'HoanThanh' ? 'Đã hoàn thành' : 'Xem & Thanh toán'}
                </div>
              </div>
            </div>
            <div className="flex items-center gap-1.5 text-base font-bold">
              <span>{activeOrder.TongTien.toLocaleString('vi-VN')}đ</span>
              <ArrowRight className="h-4 w-4" />
            </div>
          </button>
        </div>
      )}

      {/* Modal Tùy biến món (BTL 1 mục 3.1.2) */}
      {customizingGroup && selectedVariant && (
        <div className="fixed inset-0 z-40 flex items-end justify-center bg-black/45 sm:items-center sm:p-4">
          <div className="max-h-[90vh] w-full max-w-md overflow-y-auto rounded-t-3xl bg-white p-5 shadow-2xl sm:rounded-3xl sm:p-6">
            <div className="flex items-start justify-between gap-3">
              <div className="flex items-center gap-3">
                <div className="flex h-16 w-16 shrink-0 items-center justify-center overflow-hidden rounded-2xl bg-orange-50 text-amber-700 ring-1 ring-orange-100">
                  <ProductImage
                    src={selectedVariant.HinhAnh}
                    alt={selectedVariant.TenSanPham}
                    className="h-full w-full object-cover"
                    fallback={
                      <CategoryIcon maDanhMuc={selectedVariant.MaDanhMuc} className="h-7 w-7" />
                    }
                  />
                </div>
                <div>
                  <h3 className="text-lg font-bold text-stone-900">
                    {selectedVariant.TenSanPham}
                  </h3>
                  <p className="text-xs text-stone-500">{selectedVariant.MoTa}</p>
                </div>
              </div>
              <button
                onClick={() => setCustomizingMaSp(null)}
                className="rounded-full bg-stone-100 p-1.5 text-stone-600 hover:bg-stone-200"
                aria-label="Đóng"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            {/* Thông tin chi tiết theo bảng con (DoAn / Topping / Combo) */}
            {selectedVariant.LoaiSP === 'DoAn' && (
              <div className="mt-4 rounded-xl border border-amber-100 bg-amber-50/60 px-3.5 py-2.5 text-xs text-stone-700 space-y-1">
                <div className="flex flex-wrap gap-x-4 gap-y-1">
                  {selectedVariant.DinhLuong ? (
                    <span>
                      Định lượng: <strong>{selectedVariant.DinhLuong}g</strong>
                    </span>
                  ) : null}
                  {selectedVariant.HanSuDung ? (
                    <span>
                      Hạn sử dụng: <strong>{selectedVariant.HanSuDung}</strong>
                    </span>
                  ) : null}
                </div>
                {selectedVariant.CachBaoQuan && (
                  <div className="text-stone-600">
                    Bảo quản: {selectedVariant.CachBaoQuan}
                  </div>
                )}
              </div>
            )}

            {selectedVariant.LoaiSP === 'Topping' && selectedVariant.TrongLuong ? (
              <div className="mt-4 rounded-xl border border-stone-200 bg-stone-50 px-3.5 py-2 text-xs text-stone-700">
                Trọng lượng tiêu chuẩn: <strong>{selectedVariant.TrongLuong}g</strong>
              </div>
            ) : null}

            {selectedVariant.LoaiSP === 'Combo' && selectedComboDetails.length > 0 && (
              <div className="mt-4 rounded-xl border border-amber-200 bg-orange-50/60 p-3">
                <div className="mb-1.5 text-[11px] font-bold uppercase text-amber-900">
                  Bao gồm trong Combo
                </div>
                <ul className="space-y-1 text-xs text-stone-700">
                  {selectedComboDetails.map((item) => (
                    <li
                      key={`${item.MaSanPham}-${item.sizeSanPham}`}
                      className="flex items-center justify-between"
                    >
                      <span>
                        • {item.TenSanPham}{' '}
                        <span className="text-stone-500">({item.sizeSanPham})</span>
                      </span>
                      <span className="font-semibold text-amber-900">x{item.SoLuong}</span>
                    </li>
                  ))}
                </ul>
              </div>
            )}

            {/* Chọn Size */}
            <div className="mt-5">
              <div className="mb-2 text-xs font-bold uppercase text-stone-500">Chọn Size</div>
              <div className="grid grid-cols-3 gap-2">
                {customizingGroup.variants.map((v) => {
                  const active = v.size === selectedVariant.size;
                  const outOfStock = v.branchStatus === 'TamHet';
                  const price = Math.max(0, v.MucGiaApDung - v.GiaGiamThem);
                  return (
                    <button
                      key={v.size}
                      type="button"
                      disabled={outOfStock}
                      onClick={() => {
                        setChosenSize(v.size);
                        setChosenToppings([]);
                      }}
                      className={`rounded-xl border px-3 py-2 text-left text-xs transition ${
                        outOfStock
                          ? 'cursor-not-allowed border-stone-200 bg-stone-100 text-stone-400'
                          : active
                          ? 'border-amber-600 bg-orange-50 text-amber-900 ring-1 ring-amber-600'
                          : 'border-stone-200 text-stone-700 hover:bg-stone-50'
                      }`}
                    >
                      <div className="font-bold">
                        Size {v.size} {outOfStock ? '(Hết)' : ''}
                      </div>
                      <div className={outOfStock ? 'text-stone-400' : 'text-stone-500'}>
                        {price.toLocaleString('vi-VN')}đ
                        {v.LoaiSP === 'DoUong' && v.DungTich ? ` • ${v.DungTich}ml` : ''}
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>

            {/* Topping gợi ý đi kèm (DoUong_Topping / DoAn_Topping) */}
            {suggestedToppings.length > 0 && (
              <div className="mt-4">
                <div className="mb-2 text-xs font-bold uppercase text-stone-500">
                  Topping đi kèm gợi ý
                </div>
                <div className="space-y-1.5">
                  {suggestedToppings.map((tp) => {
                    const available = tp.branchStatus === 'ConMon';
                    const checked = chosenToppings.some(
                      (c) => c.MaTopping === tp.MaTopping && c.SizeTopping === tp.SizeTopping
                    );
                    return (
                      <label
                        key={`${tp.MaTopping}-${tp.SizeTopping}`}
                        className={`flex items-center justify-between rounded-xl border px-3 py-2 text-xs ${
                          available
                            ? 'cursor-pointer border-stone-200 hover:bg-orange-50/50'
                            : 'cursor-not-allowed border-stone-200 bg-stone-100/70 opacity-60'
                        }`}
                      >
                        <div className="flex items-center gap-2">
                          <input
                            type="checkbox"
                            disabled={!available}
                            checked={available && checked}
                            onChange={() =>
                              available && toggleSuggestedTopping(tp.MaTopping, tp.SizeTopping)
                            }
                          />
                          <div>
                            <span className="font-medium text-stone-800">{tp.TenSanPham}</span>
                            {tp.TrongLuong ? (
                              <span className="ml-1 text-stone-500">({tp.TrongLuong}g)</span>
                            ) : null}
                            {!available && (
                              <div className="text-[11px] text-rose-600">
                                {tp.branchStatus === 'TamHet'
                                  ? 'Tạm hết tại chi nhánh này'
                                  : 'Không mở bán tại chi nhánh này'}
                              </div>
                            )}
                          </div>
                        </div>
                        <span className="font-semibold text-amber-800">
                          +{tp.price.toLocaleString('vi-VN')}đ
                        </span>
                      </label>
                    );
                  })}
                </div>
              </div>
            )}

            {/* Ghi chú pha chế */}
            <div className="mt-4">
              <div className="mb-2 text-xs font-bold uppercase text-stone-500">
                Ghi chú pha chế
              </div>
              <div className="mb-2 flex flex-wrap gap-1.5">
                {QUICK_NOTES.map((tag) => (
                  <button
                    key={tag}
                    type="button"
                    onClick={() =>
                      setChosenNote((prev) =>
                        prev.includes(tag) ? prev : prev ? `${prev}, ${tag}` : tag
                      )
                    }
                    className="rounded-full border border-stone-200 bg-stone-50 px-2.5 py-1 text-xs text-stone-700 hover:bg-orange-50"
                  >
                    + {tag}
                  </button>
                ))}
              </div>
              <input
                type="text"
                value={chosenNote}
                onChange={(e) => setChosenNote(e.target.value)}
                placeholder="Nhập ghi chú thêm (nếu có)..."
                className="w-full rounded-xl border border-stone-300 px-3 py-2 text-sm focus:border-amber-600 focus:outline-none"
              />
            </div>

            {/* Số lượng + Nút thêm vào giỏ */}
            <div className="mt-5 flex items-center gap-3">
              <div className="flex items-center gap-2 rounded-xl border border-stone-300 px-2 py-1.5">
                <button
                  type="button"
                  onClick={() => setChosenQty((q) => Math.max(1, q - 1))}
                  className="flex h-7 w-7 items-center justify-center rounded-lg bg-stone-100 text-stone-700 hover:bg-stone-200"
                  aria-label="Giảm số lượng"
                >
                  <Minus className="h-3.5 w-3.5" />
                </button>
                <span className="w-6 text-center text-sm font-bold">{chosenQty}</span>
                <button
                  type="button"
                  onClick={() => setChosenQty((q) => q + 1)}
                  className="flex h-7 w-7 items-center justify-center rounded-lg bg-stone-100 text-stone-700 hover:bg-stone-200"
                  aria-label="Tăng số lượng"
                >
                  <Plus className="h-3.5 w-3.5" />
                </button>
              </div>

              <button
                type="button"
                disabled={busy}
                onClick={() => void handleConfirmAdd()}
                className="flex-1 rounded-xl bg-amber-600 py-3 text-sm font-bold text-white shadow-sm hover:bg-amber-700 disabled:opacity-60"
              >
                {busy ? (
                  'Đang thêm vào SQL Server...'
                ) : (
                  <>
                    Thêm vào giỏ •{' '}
                    {(
                      (Math.max(0, selectedVariant.MucGiaApDung - selectedVariant.GiaGiamThem) +
                        selectedToppingsUnitPrice) *
                      chosenQty
                    ).toLocaleString('vi-VN')}
                    đ
                  </>
                )}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Drawer / Modal Giỏ hàng & Thanh toán (BTL 1 mục 3.1.3) */}
      {cartOpen && (
        <div className="fixed inset-0 z-40 flex items-end justify-center bg-black/45 sm:items-center sm:p-4">
          <div className="max-h-[90vh] w-full max-w-lg overflow-y-auto rounded-t-3xl bg-white p-5 shadow-2xl sm:rounded-3xl sm:p-6">
            <div className="flex items-center justify-between border-b border-stone-100 pb-3">
              <div>
                <h2 className="text-lg font-bold text-stone-900">
                  Giỏ hàng & Thanh toán {activeOrder ? `(${activeOrder.MaDonHang})` : ''}
                </h2>
                <div className="text-xs text-stone-500">
                  Hạng hội viên: <strong>{currentRank.TenHang}</strong> (Chiết khấu{' '}
                  {currentRank.TiLeChietKhau}%)
                </div>
              </div>
              <button
                onClick={() => setCartOpen(false)}
                className="rounded-full bg-stone-100 p-1.5 text-stone-600 hover:bg-stone-200"
                aria-label="Đóng"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            {!activeOrder || activeLines.length === 0 ? (
              <div className="py-10 text-center">
                <div className="mx-auto mb-3 flex h-12 w-12 items-center justify-center rounded-full bg-orange-50 text-amber-600">
                  <ShoppingBag className="h-6 w-6" />
                </div>
                <p className="text-sm font-medium text-stone-700">Giỏ hàng của bạn đang trống</p>
                <p className="mt-1 text-xs text-stone-500">
                  Chọn món từ thực đơn để bắt đầu tạo đơn hàng mới.
                </p>
                <button
                  onClick={() => setCartOpen(false)}
                  className="mt-4 rounded-xl bg-amber-600 px-4 py-2 text-xs font-bold text-white hover:bg-amber-700"
                >
                  Chọn món ngay
                </button>
              </div>
            ) : (
              <>
            <div className="mt-4 space-y-2.5">
              {activeLines.map((line) => (
                <div
                  key={line.STTDong}
                  className="flex items-center justify-between gap-2 rounded-xl border border-stone-100 bg-stone-50 p-3"
                >
                  <div className="min-w-0 flex-1">
                    <div className="text-sm font-semibold text-stone-900">
                      {getProductName(line.MaSanPham, line.size)}{' '}
                      <span className="text-xs font-normal text-stone-500">({line.size})</span>
                    </div>
                    <div className="text-xs text-stone-500">
                      {line.DonGia.toLocaleString('vi-VN')}đ{' '}
                      {line.GhiChu ? `• ${line.GhiChu}` : ''}
                    </div>
                  </div>

                  {activeOrder.TrangThaiDon !== 'HoanThanh' ? (
                    <div className="flex items-center gap-1.5">
                      <button
                        disabled={busy}
                        onClick={() =>
                          void handleUpdateLine(
                            line.MaDonHang,
                            line.STTDong,
                            line.SoLuong - 1,
                            line.GhiChu
                          )
                        }
                        className="h-7 w-7 rounded-lg border border-stone-300 bg-white text-sm font-bold hover:bg-stone-100 disabled:opacity-50"
                      >
                        -
                      </button>
                      <span className="w-6 text-center text-sm font-semibold">{line.SoLuong}</span>
                      <button
                        disabled={busy}
                        onClick={() =>
                          void handleUpdateLine(
                            line.MaDonHang,
                            line.STTDong,
                            line.SoLuong + 1,
                            line.GhiChu
                          )
                        }
                        className="h-7 w-7 rounded-lg border border-stone-300 bg-white text-sm font-bold hover:bg-stone-100 disabled:opacity-50"
                      >
                        +
                      </button>
                      <button
                        disabled={busy}
                        onClick={() => void handleDeleteLine(line.MaDonHang, line.STTDong)}
                        className="ml-1 rounded-lg px-2 py-1 text-xs font-medium text-rose-600 hover:bg-rose-50 disabled:opacity-50"
                      >
                        Xóa
                      </button>
                    </div>
                  ) : (
                    <span className="text-sm font-semibold text-stone-700">x{line.SoLuong}</span>
                  )}
                </div>
              ))}
            </div>

            {activeOrder.TrangThaiDon !== 'HoanThanh' && (
              <div className="mt-4 space-y-2 border-t border-stone-100 pt-3">
                <div className="text-xs font-bold text-stone-700">
                  Áp dụng Voucher từ ví — Hàm fn_LayVoucherKhaDungChoDonHang (
                  {displayedEligibleVouchers.filter((v) => v.CoTheApDung).length}/
                  {displayedEligibleVouchers.length} khả dụng):
                </div>
                {displayedEligibleVouchers.length === 0 ? (
                  <div className="text-xs text-stone-400">
                    Chưa có voucher chưa sử dụng trong ví. Sang màn hình Hội viên để đổi điểm!
                  </div>
                ) : (
                  <div className="space-y-1.5">
                    {displayedEligibleVouchers.map((vc) => {
                      const isEligible = vc.CoTheApDung;
                      const checked = effectiveSelectedVouchers.some(
                        (s) => s.MaVoucher === vc.MaVoucher && s.ID === vc.ID
                      );
                      const hsdText = String(vc.HanSuDung ?? '').slice(0, 10);
                      return (
                        <label
                          key={`${vc.MaVoucher}-${vc.ID}`}
                          className={`flex items-center justify-between rounded-xl border border-stone-200 px-3 py-2 text-xs ${
                            isEligible
                              ? 'cursor-pointer hover:bg-orange-50/50'
                              : 'cursor-not-allowed bg-stone-100/70 opacity-60'
                          }`}
                        >
                          <div className="flex items-center gap-2">
                            <input
                              type="checkbox"
                              disabled={!isEligible}
                              checked={checked}
                              onChange={() => isEligible && toggleVoucher(vc.MaVoucher, vc.ID)}
                            />
                            <div>
                              <span className="font-medium text-stone-800">
                                {vc.TenVoucher} (#{vc.ID})
                              </span>
                              {isEligible ? (
                                <div className="text-[11px] text-emerald-700">
                                  Dự kiến giảm: -{vc.MucGiamDuKien.toLocaleString('vi-VN')}đ
                                </div>
                              ) : (
                                <div className="text-[11px] text-rose-600">
                                  {vc.LyDoKhongHopLe ?? 'Không đủ điều kiện áp dụng'}
                                </div>
                              )}
                            </div>
                          </div>
                          <span className="text-stone-400">HSD: {hsdText}</span>
                        </label>
                      );
                    })}
                  </div>
                )}
              </div>
            )}

            {isOrderCompleted && usedOrderVouchers.length > 0 && (
              <div className="mt-4 space-y-1.5 border-t border-stone-100 pt-3">
                <div className="text-xs font-bold text-stone-700">
                  Voucher đã áp dụng cho đơn hàng:
                </div>
                {usedOrderVouchers.map((vc) => {
                  const info = vouchers.find((v) => v.MaVoucher === vc.MaVoucher);
                  return (
                    <div
                      key={`${vc.MaVoucher}-${vc.ID}`}
                      className="flex items-center justify-between rounded-xl border border-emerald-200 bg-emerald-50/50 px-3 py-2 text-xs"
                    >
                      <span className="font-medium text-stone-800">
                        {info?.TenVoucher ?? vc.MaVoucher} (#{vc.ID})
                      </span>
                      <span className="font-semibold text-emerald-700">
                        -{Number(vc.SoTienThucGiam).toLocaleString('vi-VN')}đ
                      </span>
                    </div>
                  );
                })}
              </div>
            )}

            <div className="mt-4 space-y-1.5 border-t border-stone-200 pt-3 text-sm">
              <div className="flex justify-between text-stone-600">
                <span>Tổng tiền (Trigger DonHang.TongTien):</span>
                <span className="font-semibold text-stone-900">
                  {activeOrder.TongTien.toLocaleString('vi-VN')}đ
                </span>
              </div>
              {displayedDiscount.giamHang > 0 && (
                <div className="flex justify-between text-xs text-emerald-700">
                  <span>• Ưu đãi hạng {currentRank.TenHang} ({currentRank.TiLeChietKhau}%):</span>
                  <span>-{displayedDiscount.giamHang.toLocaleString('vi-VN')}đ</span>
                </div>
              )}
              {displayedDiscount.giamVoucher > 0 && (
                <div className="flex justify-between text-xs text-emerald-700">
                  <span>• Giảm từ Voucher (fn_TinhTongGiamGiaDonHang):</span>
                  <span>-{displayedDiscount.giamVoucher.toLocaleString('vi-VN')}đ</span>
                </div>
              )}
              <div className="flex justify-between border-t border-dashed border-stone-200 pt-2 text-base font-bold text-amber-900">
                <span>Thành tiền thanh toán:</span>
                <span>{displayedDiscount.thanhToan.toLocaleString('vi-VN')}đ</span>
              </div>
            </div>

            <div className="mt-5">
              {activeOrder.TrangThaiDon !== 'HoanThanh' ? (
                <button
                  disabled={busy}
                  onClick={() => void handleComplete()}
                  className="w-full rounded-xl bg-amber-800 py-3 text-sm font-bold text-white shadow-sm hover:bg-amber-900 disabled:opacity-60"
                >
                  {busy ? 'Đang thanh toán...' : 'Xác nhận Đặt hàng & Thanh toán'}
                </button>
              ) : (
                <button
                  onClick={() => {
                    setActiveOrderId(null);
                    setCartOpen(false);
                  }}
                  className="w-full rounded-xl border border-stone-300 py-2.5 text-sm font-semibold text-stone-700 hover:bg-stone-50"
                >
                  Tạo đơn hàng mới
                </button>
              )}
            </div>
              </>
            )}
          </div>
        </div>
      )}
    </div>
  );
}

export default function DatHangPage() {
  return (
    <Suspense
      fallback={
        <div className="py-16 text-center text-sm text-stone-500">
          Đang tải thực đơn &amp; giỏ hàng...
        </div>
      }
    >
      <DatHangContent />
    </Suspense>
  );
}
