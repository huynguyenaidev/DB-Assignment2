'use client';

import dynamic from 'next/dynamic';
import Link from 'next/link';
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  AlertCircle,
  ArrowRight,
  LocateFixed,
  MapPin,
  SlidersHorizontal,
} from 'lucide-react';
import { useDb } from '../lib/DbContext';
import { MOCK_FALLBACK_PRODUCTS, PRESET_LOCATIONS } from '../lib/mockSpatialBranches';
import { ExcludedBranch, NearbyBranch, NearbyBranchesResponse } from '../lib/types';

const BranchMap = dynamic(() => import('../components/BranchMap'), {
  ssr: false,
  loading: () => (
    <div className="flex h-full w-full items-center justify-center bg-stone-100 text-sm text-stone-500">
      Đang tải bản đồ...
    </div>
  ),
});

const RADIUS_PRESETS = [2, 5, 10, 20];
const MIN_RADIUS_KM = 0.5;
const MAX_RADIUS_KM = 30;
const DEFAULT_LOCATION = PRESET_LOCATIONS[0];

function formatDistance(meters: number): string {
  if (meters < 1000) return `${Math.round(meters)} m`;
  return `${(meters / 1000).toFixed(2)} km`;
}

function closedStatusLabel(status: NearbyBranch['TrangThai']): string {
  return status === 'TamNgung' ? 'Tạm ngưng' : 'Đóng cửa';
}

function exclusionLabel(reason: ExcludedBranch['LyDoLoai']): string {
  switch (reason) {
    case 'TamNgung':
      return 'Tạm ngưng';
    case 'DongCua':
      return 'Đóng cửa';
    case 'NgoaiGioMoCua':
      return 'Ngoài giờ mở cửa';
    case 'TamHet':
      return 'Tạm hết món';
    case 'KhongBan':
      return 'Không bán món này';
  }
}

interface ProductOption {
  value: string; // `${MaSanPham}__${size}`
  MaSanPham: string;
  size: string;
  TenSanPham: string;
  MaDanhMuc: string;
  TenDanhMuc: string;
}

export default function TimChiNhanhPage() {
  const { sanPhams, danhMucs, findNearbyBranches } = useDb();

  // Vị trí hiện tại & input thủ công
  const [userLat, setUserLat] = useState<number>(DEFAULT_LOCATION.lat);
  const [userLng, setUserLng] = useState<number>(DEFAULT_LOCATION.lng);
  const [latInput, setLatInput] = useState<string>(String(DEFAULT_LOCATION.lat));
  const [lngInput, setLngInput] = useState<string>(String(DEFAULT_LOCATION.lng));
  const [coordError, setCoordError] = useState<string | null>(null);
  const [gpsStatus, setGpsStatus] = useState<string | null>(null);
  const [showCoords, setShowCoords] = useState<boolean>(false);

  // Bộ lọc tìm kiếm
  const [selectedProductKey, setSelectedProductKey] = useState<string>('');
  const [radiusKm, setRadiusKm] = useState<number>(5);
  const [radiusInput, setRadiusInput] = useState<string>('5');
  const [radiusError, setRadiusError] = useState<string | null>(null);
  const [onlyOpen, setOnlyOpen] = useState<boolean>(true);
  const [onlyOpenNow, setOnlyOpenNow] = useState<boolean>(false);
  const [showExcluded, setShowExcluded] = useState<boolean>(false);
  const [excludedListOpen, setExcludedListOpen] = useState<boolean>(true);

  // Kết quả & trạng thái UI
  const [branches, setBranches] = useState<NearbyBranch[]>([]);
  const [excludedBranches, setExcludedBranches] = useState<ExcludedBranch[]>([]);
  const [meta, setMeta] = useState<NearbyBranchesResponse['meta'] | null>(null);
  const [searching, setSearching] = useState<boolean>(true);
  const [searchError, setSearchError] = useState<string | null>(null);
  const [selectedBranchId, setSelectedBranchId] = useState<string | null>(null);
  const [searchNonce, setSearchNonce] = useState<number>(0);

  const requestSeqRef = useRef(0);

  // Dùng danh sách sản phẩm thật từ DbContext; nếu chưa bật SQL Server thì fallback về danh sách khớp 02_seed_data.sql
  const groupedProducts = useMemo(() => {
    const danhMucMap = new Map(danhMucs.map((dm) => [dm.MaDanhMuc, dm.TenDanhMuc]));
    const items: ProductOption[] =
      sanPhams.length > 0
        ? sanPhams.map((sp) => ({
            value: `${sp.MaSanPham}__${sp.size}`,
            MaSanPham: sp.MaSanPham,
            size: sp.size,
            TenSanPham: sp.TenSanPham,
            MaDanhMuc: sp.MaDanhMuc,
            TenDanhMuc: danhMucMap.get(sp.MaDanhMuc) ?? sp.MaDanhMuc,
          }))
        : MOCK_FALLBACK_PRODUCTS.map((p) => ({
            value: `${p.MaSanPham}__${p.size}`,
            MaSanPham: p.MaSanPham,
            size: p.size,
            TenSanPham: p.TenSanPham,
            MaDanhMuc: p.MaDanhMuc,
            TenDanhMuc: p.TenDanhMuc,
          }));

    const groups = new Map<string, { label: string; items: ProductOption[] }>();
    for (const item of items) {
      const existing = groups.get(item.MaDanhMuc);
      if (existing) {
        existing.items.push(item);
      } else {
        groups.set(item.MaDanhMuc, { label: item.TenDanhMuc, items: [item] });
      }
    }
    return {
      groups: Array.from(groups.entries()),
      allItems: items,
    };
  }, [sanPhams, danhMucs]);

  const selectedProduct = useMemo(() => {
    if (!selectedProductKey) return null;
    return groupedProducts.allItems.find((p) => p.value === selectedProductKey) ?? null;
  }, [selectedProductKey, groupedProducts.allItems]);

  const selectedProductLabel = selectedProduct
    ? `${selectedProduct.TenSanPham} (${selectedProduct.size})`
    : null;

  const runSearch = useCallback(
    async (params: {
      lat: number;
      lng: number;
      radiusKm: number;
      product: ProductOption | null;
      onlyOpen: boolean;
      onlyOpenNow: boolean;
      showExcluded: boolean;
    }) => {
      const seq = ++requestSeqRef.current;
      setSearching(true);
      try {
        const res = await findNearbyBranches({
          lat: params.lat,
          lng: params.lng,
          radiusKm: params.radiusKm,
          maSanPham: params.product?.MaSanPham ?? null,
          size: params.product?.size ?? null,
          onlyOpen: params.onlyOpen,
          onlyOpenNow: params.onlyOpenNow,
          showExcluded: params.showExcluded,
        });

        if (seq !== requestSeqRef.current) return;

        if (!res.ok || !res.data) {
          setSearchError(res.message || 'Không thể tải danh sách chi nhánh.');
          setBranches([]);
          setExcludedBranches([]);
          setMeta(null);
          return;
        }

        setSearchError(null);
        setBranches(res.data.branches);
        setExcludedBranches(res.data.excluded);
        setMeta(res.data.meta);
        setSelectedBranchId((prev) =>
          prev &&
          (res.data?.branches.some((b) => b.MaChiNhanh === prev) ||
            res.data?.excluded.some((b) => b.MaChiNhanh === prev))
            ? prev
            : null
        );
      } finally {
        if (seq === requestSeqRef.current) {
          setSearching(false);
        }
      }
    },
    [findNearbyBranches]
  );

  // Debounce truy vấn khi đổi vị trí, bán kính, món hoặc trạng thái lọc
  useEffect(() => {
    const timer = window.setTimeout(() => {
      void runSearch({
        lat: userLat,
        lng: userLng,
        radiusKm,
        product: selectedProduct,
        onlyOpen,
        onlyOpenNow,
        showExcluded,
      });
    }, 220);

    return () => {
      window.clearTimeout(timer);
    };
  }, [userLat, userLng, radiusKm, selectedProduct, onlyOpen, onlyOpenNow, showExcluded, searchNonce, runSearch]);

  const applyCoordinates = useCallback((lat: number, lng: number) => {
    const roundedLat = Math.round(lat * 1_000_000) / 1_000_000;
    const roundedLng = Math.round(lng * 1_000_000) / 1_000_000;
    setUserLat(roundedLat);
    setUserLng(roundedLng);
    setLatInput(String(roundedLat));
    setLngInput(String(roundedLng));
    setCoordError(null);
    setGpsStatus(null);
  }, []);

  const handleManualCoordsSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const parsedLat = Number(latInput);
    const parsedLng = Number(lngInput);

    if (!Number.isFinite(parsedLat) || parsedLat < -90 || parsedLat > 90) {
      setCoordError('Vĩ độ phải nằm trong khoảng [-90, 90].');
      return;
    }
    if (!Number.isFinite(parsedLng) || parsedLng < -180 || parsedLng > 180) {
      setCoordError('Kinh độ phải nằm trong khoảng [-180, 180].');
      return;
    }

    applyCoordinates(parsedLat, parsedLng);
    setSearchNonce((n) => n + 1);
  };

  const applyRadius = useCallback((nextKm: number) => {
    const rounded = Math.round(nextKm * 10) / 10;
    setRadiusKm(rounded);
    setRadiusInput(String(rounded));
    setRadiusError(null);
  }, []);

  const handleRadiusInputChange = (raw: string) => {
    setRadiusInput(raw);
    if (raw.trim() === '') {
      setRadiusError(`Nhập từ ${MIN_RADIUS_KM} đến ${MAX_RADIUS_KM} km`);
      return;
    }
    const parsed = Number(raw);
    if (!Number.isFinite(parsed) || parsed < MIN_RADIUS_KM || parsed > MAX_RADIUS_KM) {
      setRadiusError(`Nhập từ ${MIN_RADIUS_KM} đến ${MAX_RADIUS_KM} km`);
      return;
    }
    setRadiusError(null);
    setRadiusKm(Math.round(parsed * 10) / 10);
  };

  const commitRadiusInput = () => {
    const parsed = Number(radiusInput);
    if (!Number.isFinite(parsed) || radiusInput.trim() === '') {
      setRadiusInput(String(radiusKm));
      setRadiusError(null);
      return;
    }
    const clamped = Math.min(MAX_RADIUS_KM, Math.max(MIN_RADIUS_KM, parsed));
    applyRadius(clamped);
  };

  const handleGetGps = () => {
    if (typeof navigator === 'undefined' || !navigator.geolocation) {
      setGpsStatus('Trình duyệt không hỗ trợ định vị.');
      return;
    }

    setGpsStatus('Đang lấy vị trí...');
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        applyCoordinates(pos.coords.latitude, pos.coords.longitude);
      },
      () => {
        setGpsStatus('Không lấy được vị trí. Hãy chọn khu vực hoặc chạm bản đồ.');
      },
      { enableHighAccuracy: true, timeout: 8000 }
    );
  };

  return (
    <div className="space-y-4 pb-8">
      {/* Header gọn 1 dòng */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-bold text-stone-900">Tìm chi nhánh</h1>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={handleGetGps}
            className="inline-flex items-center gap-1.5 rounded-xl border border-stone-200 bg-white px-3 py-2 text-xs font-semibold text-stone-700 transition hover:border-amber-300 hover:bg-amber-50 hover:text-amber-900"
          >
            <LocateFixed className="h-3.5 w-3.5 text-sky-600" />
            Vị trí của tôi
          </button>

          <button
            type="button"
            onClick={() => setShowCoords((v) => !v)}
            className={`inline-flex items-center gap-1.5 rounded-xl border px-3 py-2 text-xs font-semibold transition ${
              showCoords
                ? 'border-amber-700 bg-amber-50 text-amber-900'
                : 'border-stone-200 bg-white text-stone-700 hover:border-amber-300 hover:bg-amber-50'
            }`}
          >
            <SlidersHorizontal className="h-3.5 w-3.5" />
            <span>Tọa độ</span>
            <span className="font-mono text-[11px] font-normal text-stone-500 tabular-nums">
              {userLat.toFixed(3)}, {userLng.toFixed(3)}
            </span>
          </button>
        </div>
      </div>

      {/* Thanh bộ lọc ngang */}
      <section className="space-y-3 rounded-2xl border border-stone-200 bg-white p-4 shadow-2xs">
        <div className="grid gap-4 lg:grid-cols-12 lg:items-end">
          {/* Món cần tìm */}
          <div className="space-y-1.5 lg:col-span-4">
            <label
              htmlFor="spatial-product-select"
              className="block text-xs font-semibold text-stone-600"
            >
              Món cần tìm
            </label>
            <select
              id="spatial-product-select"
              value={selectedProductKey}
              onChange={(e) => setSelectedProductKey(e.target.value)}
              className="w-full rounded-xl border border-stone-300 bg-white px-3 py-2 text-sm text-stone-900 focus:border-amber-600 focus:outline-none focus:ring-1 focus:ring-amber-600"
            >
              <option value="">Không lọc theo món</option>
              {groupedProducts.groups.map(([dmKey, group]) => (
                <optgroup key={dmKey} label={group.label}>
                  {group.items.map((item) => (
                    <option key={item.value} value={item.value}>
                      {item.TenSanPham} ({item.size})
                    </option>
                  ))}
                </optgroup>
              ))}
            </select>
          </div>

          {/* Khu vực */}
          <div className="space-y-1.5 lg:col-span-5">
            <span className="block text-xs font-semibold text-stone-600">Khu vực</span>
            <div className="flex flex-wrap gap-1.5">
              {PRESET_LOCATIONS.map((preset) => {
                const isActive =
                  Math.abs(userLat - preset.lat) < 0.0001 &&
                  Math.abs(userLng - preset.lng) < 0.0001;
                return (
                  <button
                    key={preset.id}
                    type="button"
                    onClick={() => applyCoordinates(preset.lat, preset.lng)}
                    className={`rounded-full border px-3 py-1.5 text-xs font-medium transition ${
                      isActive
                        ? 'border-amber-800 bg-amber-800 text-white'
                        : 'border-stone-200 bg-stone-50 text-stone-700 hover:border-amber-300 hover:bg-amber-50'
                    }`}
                  >
                    {preset.shortLabel}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Bán kính */}
          <div className="space-y-1.5 lg:col-span-3">
            <div className="flex items-center justify-between gap-2 text-xs">
              <label htmlFor="spatial-radius-input" className="font-semibold text-stone-600">
                Bán kính
              </label>
              <div className="inline-flex items-center overflow-hidden rounded-lg border border-stone-300 bg-white focus-within:border-amber-600 focus-within:ring-1 focus-within:ring-amber-600">
                <input
                  id="spatial-radius-input"
                  type="number"
                  min={MIN_RADIUS_KM}
                  max={MAX_RADIUS_KM}
                  step={0.5}
                  value={radiusInput}
                  onChange={(e) => handleRadiusInputChange(e.target.value)}
                  onBlur={commitRadiusInput}
                  onKeyDown={(e) => {
                    if (e.key === 'Enter') {
                      e.preventDefault();
                      commitRadiusInput();
                    }
                  }}
                  aria-label="Bán kính tìm kiếm (km)"
                  className="w-14 px-2 py-0.5 text-right font-semibold text-amber-800 tabular-nums focus:outline-none"
                />
                <span className="border-l border-stone-200 bg-stone-50 px-1.5 py-0.5 text-[11px] font-medium text-stone-500">
                  km
                </span>
              </div>
            </div>
            <input
              type="range"
              min={MIN_RADIUS_KM}
              max={MAX_RADIUS_KM}
              step={0.5}
              value={radiusKm}
              onChange={(e) => applyRadius(Number(e.target.value))}
              className="block w-full accent-amber-700"
            />
            <div className="grid grid-cols-4 gap-1">
              {RADIUS_PRESETS.map((r) => (
                <button
                  key={r}
                  type="button"
                  onClick={() => applyRadius(r)}
                  className={`rounded-lg border py-1 text-[11px] font-semibold transition ${
                    radiusKm === r
                      ? 'border-amber-700 bg-amber-50 text-amber-900'
                      : 'border-stone-200 text-stone-600 hover:bg-stone-50'
                  }`}
                >
                  {r} km
                </button>
              ))}
            </div>
            {radiusError && (
              <p className="text-[11px] font-medium text-rose-700">{radiusError}</p>
            )}
          </div>
        </div>

        {/* Form nhập tọa độ thủ công (mở khi bấm nút Tọa độ) */}
        {showCoords && (
          <form
            onSubmit={handleManualCoordsSubmit}
            className="space-y-2 border-t border-stone-100 pt-3"
          >
            <div className="flex flex-col gap-2 sm:flex-row sm:items-end">
              <label className="block flex-1">
                <span className="text-[11px] font-medium text-stone-600">Vĩ độ</span>
                <input
                  type="number"
                  step="any"
                  value={latInput}
                  onChange={(e) => setLatInput(e.target.value)}
                  className="mt-0.5 w-full rounded-lg border border-stone-300 px-2.5 py-1.5 font-mono text-xs text-stone-900 focus:border-amber-600 focus:outline-none focus:ring-1 focus:ring-amber-600"
                />
              </label>
              <label className="block flex-1">
                <span className="text-[11px] font-medium text-stone-600">Kinh độ</span>
                <input
                  type="number"
                  step="any"
                  value={lngInput}
                  onChange={(e) => setLngInput(e.target.value)}
                  className="mt-0.5 w-full rounded-lg border border-stone-300 px-2.5 py-1.5 font-mono text-xs text-stone-900 focus:border-amber-600 focus:outline-none focus:ring-1 focus:ring-amber-600"
                />
              </label>
              <button
                type="submit"
                className="shrink-0 rounded-lg bg-amber-800 px-4 py-1.5 text-xs font-semibold text-white transition hover:bg-amber-900"
              >
                Áp dụng
              </button>
            </div>
            {coordError && (
              <p className="flex items-center gap-1.5 text-xs font-medium text-rose-700">
                <AlertCircle className="h-3.5 w-3.5 shrink-0" />
                {coordError}
              </p>
            )}
          </form>
        )}

        {/* Dòng tùy chọn gọn */}
        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-stone-100 pt-3">
          <div className="flex flex-wrap items-center gap-x-5 gap-y-2">
            <label className="flex cursor-pointer items-center gap-2 text-xs font-medium text-stone-700">
              <input
                type="checkbox"
                checked={onlyOpen}
                onChange={(e) => setOnlyOpen(e.target.checked)}
                className="h-4 w-4 rounded border-stone-300 accent-amber-700"
              />
              <span>Chỉ quán đang mở</span>
            </label>
            <label className="flex cursor-pointer items-center gap-2 text-xs font-medium text-stone-700">
              <input
                type="checkbox"
                checked={onlyOpenNow}
                onChange={(e) => setOnlyOpenNow(e.target.checked)}
                className="h-4 w-4 rounded border-stone-300 accent-amber-700"
              />
              <span>Đang trong giờ mở cửa</span>
            </label>
            <label className="flex cursor-pointer items-center gap-2 text-xs font-medium text-stone-700">
              <input
                type="checkbox"
                checked={showExcluded}
                onChange={(e) => setShowExcluded(e.target.checked)}
                className="h-4 w-4 rounded border-stone-300 accent-amber-700"
              />
              <span>
                Hiện quán bị loại ({meta?.totalExcluded ?? excludedBranches.length})
              </span>
            </label>
          </div>

          <span className={`text-xs ${gpsStatus ? 'text-sky-700' : 'text-stone-500'}`}>
            {gpsStatus ?? 'Chạm bản đồ hoặc kéo ghim xanh để đổi vị trí'}
          </span>
        </div>
      </section>

      {/* Khối chính: Danh sách kết quả (trái 5/12) | Bản đồ (phải 7/12) */}
      <div className="grid gap-5 lg:grid-cols-12">
        {/* Danh sách kết quả cuộn độc lập */}
        <section className="flex flex-col overflow-hidden rounded-2xl border border-stone-200 bg-white shadow-2xs lg:col-span-5 lg:h-[580px]">
          <div className="flex items-center justify-between border-b border-stone-100 px-4 py-3">
            <h2 className="text-sm font-bold text-stone-900">
              {branches.length > 0
                ? `${branches.length} chi nhánh gần nhất`
                : 'Không có chi nhánh phù hợp'}
            </h2>
            {searching && meta && (
              <span className="text-xs text-stone-500">Đang cập nhật...</span>
            )}
          </div>

          <div
            className={`flex-1 space-y-2.5 overflow-y-auto p-3 transition-opacity ${
              searching && meta ? 'opacity-70' : ''
            }`}
          >
            {searchError && (
              <div className="rounded-xl border border-rose-200 bg-rose-50 px-3 py-2.5 text-xs font-medium text-rose-800">
                {searchError}
              </div>
            )}

            {searching && !meta ? (
              [1, 2, 3].map((k) => (
                <div
                  key={k}
                  className="h-24 animate-pulse rounded-xl border border-stone-100 bg-stone-100"
                />
              ))
            ) : branches.length === 0 ? (
              <div className="rounded-xl border border-dashed border-stone-300 bg-stone-50 p-6 text-center">
                <MapPin className="mx-auto h-6 w-6 text-stone-400" />
                <p className="mt-2 text-sm font-semibold text-stone-700">
                  Không có chi nhánh trong {radiusKm} km
                </p>
                <div className="mt-4 flex flex-wrap justify-center gap-2">
                  {radiusKm < 15 && (
                    <button
                      type="button"
                      onClick={() => applyRadius(15)}
                      className="rounded-lg bg-amber-800 px-3 py-1.5 text-xs font-semibold text-white hover:bg-amber-900"
                    >
                      Mở rộng 15 km
                    </button>
                  )}
                  {selectedProductKey && (
                    <button
                      type="button"
                      onClick={() => setSelectedProductKey('')}
                      className="rounded-lg border border-stone-300 bg-white px-3 py-1.5 text-xs font-semibold text-stone-700 hover:bg-stone-100"
                    >
                      Bỏ lọc món
                    </button>
                  )}
                </div>
              </div>
            ) : (
              branches.map((branch, idx) => {
                const rank = idx + 1;
                const isSelected = selectedBranchId === branch.MaChiNhanh;
                const isOpen = branch.TrangThai === 'DangMoBan';

                return (
                  <article
                    key={branch.MaChiNhanh}
                    onClick={() => setSelectedBranchId(branch.MaChiNhanh)}
                    className={`cursor-pointer rounded-xl border p-3.5 transition ${
                      isSelected
                        ? 'border-amber-600 bg-amber-50/60 shadow-xs'
                        : 'border-stone-200 bg-white hover:border-amber-300 hover:bg-stone-50/60'
                    }`}
                  >
                    <div className="flex items-start justify-between gap-2">
                      <div className="flex min-w-0 items-center gap-2">
                        <span
                          className={`inline-flex h-6 w-6 shrink-0 items-center justify-center rounded-full text-xs font-bold text-white ${
                            isSelected ? 'bg-amber-800' : 'bg-emerald-700'
                          }`}
                        >
                          #{rank}
                        </span>
                        <h3 className="truncate text-sm font-bold text-stone-900">
                          {branch.TenChiNhanh}
                        </h3>
                      </div>
                      <span className="shrink-0 rounded-lg bg-emerald-50 px-2 py-0.5 text-xs font-bold text-emerald-800 tabular-nums">
                        {formatDistance(branch.KhoangCachMet)}
                      </span>
                    </div>

                    <p className="mt-1.5 pl-8 text-xs text-stone-600">{branch.DiaChi}</p>

                    <div className="mt-2.5 flex flex-wrap items-center justify-between gap-2 pl-8">
                      <div className="flex flex-wrap items-center gap-1.5 text-[11px] text-stone-500">
                        <span className="tabular-nums">
                          {branch.GioMoCua} – {branch.GioDongCua}
                        </span>
                        {branch.SDT && (
                          <>
                            <span>·</span>
                            <span className="tabular-nums">{branch.SDT}</span>
                          </>
                        )}
                        {!isOpen && (
                          <span className="rounded-full border border-stone-200 bg-stone-100 px-2 py-0.5 font-semibold text-stone-600">
                            {closedStatusLabel(branch.TrangThai)}
                          </span>
                        )}
                        {selectedProductLabel && branch.TrangThaiMon === 'ConMon' && (
                          <span className="rounded-full border border-emerald-200 bg-emerald-50 px-2 py-0.5 font-semibold text-emerald-700">
                            Còn món
                          </span>
                        )}
                      </div>

                      {isOpen ? (
                        <Link
                          href={`/dat-hang?chiNhanh=${encodeURIComponent(branch.MaChiNhanh)}`}
                          onClick={(e) => e.stopPropagation()}
                          className="inline-flex shrink-0 items-center gap-1 rounded-lg bg-amber-800 px-3 py-1.5 text-xs font-semibold text-white transition hover:bg-amber-900"
                        >
                          Đặt hàng
                          <ArrowRight className="h-3.5 w-3.5" />
                        </Link>
                      ) : (
                        <span className="text-[11px] font-medium text-stone-400">
                          Tạm ngưng nhận đơn
                        </span>
                      )}
                    </div>
                  </article>
                );
              })
            )}

            {showExcluded && excludedBranches.length > 0 && (
              <div className="mt-3 rounded-xl border border-stone-200 bg-stone-50/80">
                <button
                  type="button"
                  onClick={() => setExcludedListOpen((v) => !v)}
                  className="flex w-full items-center justify-between px-3 py-2 text-left text-xs font-semibold text-stone-600 transition hover:text-stone-800"
                >
                  <span>Chi nhánh bị loại ({excludedBranches.length})</span>
                  <span className="text-[11px] font-medium text-stone-500">
                    {excludedListOpen ? 'Ẩn' : 'Hiện'}
                  </span>
                </button>
                {excludedListOpen && (
                  <div className="space-y-2 border-t border-stone-200/80 p-2.5">
                    {excludedBranches.map((branch) => {
                      const isSelected = selectedBranchId === branch.MaChiNhanh;
                      return (
                        <article
                          key={branch.MaChiNhanh}
                          onClick={() => setSelectedBranchId(branch.MaChiNhanh)}
                          className={`cursor-pointer rounded-lg border p-2.5 transition ${
                            isSelected
                              ? 'border-stone-400 bg-white shadow-xs'
                              : 'border-stone-200/80 bg-white/75 hover:border-stone-300 hover:bg-white'
                          }`}
                        >
                          <div className="flex items-start justify-between gap-2">
                            <h3 className="truncate text-xs font-semibold text-stone-700">
                              {branch.TenChiNhanh}
                            </h3>
                            <span className="shrink-0 rounded-md bg-stone-100 px-1.5 py-0.5 text-[11px] font-medium text-stone-600 tabular-nums">
                              {formatDistance(branch.KhoangCachMet)}
                            </span>
                          </div>
                          <p className="mt-1 text-[11px] text-stone-500">{branch.DiaChi}</p>
                          <div className="mt-1.5 flex flex-wrap items-center gap-1.5 text-[11px]">
                            <span className="rounded-md bg-rose-50 px-1.5 py-0.5 font-semibold text-rose-800">
                              {exclusionLabel(branch.LyDoLoai)}
                            </span>
                            <span className="text-stone-400 tabular-nums">
                              {branch.GioMoCua} – {branch.GioDongCua}
                            </span>
                          </div>
                        </article>
                      );
                    })}
                  </div>
                )}
              </div>
            )}
          </div>
        </section>

        {/* Bản đồ tràn khung */}
        <div className="relative h-[440px] overflow-hidden rounded-2xl border border-stone-200 bg-white shadow-2xs lg:col-span-7 lg:h-[580px]">
          <div className="pointer-events-none absolute right-3 top-3 z-10 flex flex-wrap items-center gap-2.5 rounded-full border border-stone-200/90 bg-white/95 px-3 py-1 text-[11px] font-medium text-stone-700 shadow-xs backdrop-blur-xs">
            <span className="inline-flex items-center gap-1.5">
              <span className="h-2 w-2 rounded-full bg-blue-600" />
              Bạn
            </span>
            <span className="inline-flex items-center gap-1.5">
              <span className="h-2 w-2 rounded-full bg-emerald-700" />
              Phù hợp
            </span>
            <span className="inline-flex items-center gap-1.5">
              <span className="h-2 w-2 rounded-full bg-amber-800" />
              Đang chọn
            </span>
            {showExcluded && (
              <span className="inline-flex items-center gap-1.5">
                <span className="h-2 w-2 rounded-full bg-slate-400" />
                Bị loại
              </span>
            )}
          </div>

          <BranchMap
            userLat={userLat}
            userLng={userLng}
            radiusKm={radiusKm}
            branches={branches}
            excludedBranches={excludedBranches}
            showExcluded={showExcluded}
            selectedBranchId={selectedBranchId}
            selectedProductLabel={selectedProductLabel}
            onSelectLocation={applyCoordinates}
            onSelectBranch={setSelectedBranchId}
          />
        </div>
      </div>
    </div>
  );
}
