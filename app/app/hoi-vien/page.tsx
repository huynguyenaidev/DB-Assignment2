'use client';

import { useState } from 'react';
import { Award, Gift, Minus, Plus, Ticket } from 'lucide-react';
import { useDb } from '../lib/DbContext';

export default function HoiVienPage() {
  const {
    khachHangs,
    hangHoiViens,
    vouchers,
    voucherCaNhans,
    spDoiDiemLayVoucher,
    getCurrentRank,
  } = useDb();

  const [selectedKh, setSelectedKh] = useState(khachHangs[0]?.MaKH ?? 'KH01');
  const [qtyMap, setQtyMap] = useState<Record<string, number>>({});
  const [tab, setTab] = useState<'ChuaSuDung' | 'DaSuDung'>('ChuaSuDung');
  const [feedback, setFeedback] = useState<{ ok: boolean; text: string } | null>(null);

  const kh = khachHangs.find((k) => k.MaKH === selectedKh) ?? khachHangs[0];
  const currentRank = getCurrentRank(kh.MaKH);
  const nextRank = hangHoiViens.find(
    (h) => h.DiemTichLuyToiThieu > currentRank.DiemTichLuyToiThieu
  );

  const progressPct = nextRank
    ? Math.min(100, Math.round((kh.DiemTichLuy / nextRank.DiemTichLuyToiThieu) * 100))
    : 100;

  const myVouchers = voucherCaNhans.filter(
    (vc) => vc.MaNguoiSoHuu === kh.MaKH && vc.TrangThai === tab
  );

  const handleRedeem = (maVoucher: string) => {
    const qty = qtyMap[maVoucher] ?? 1;
    const res = spDoiDiemLayVoucher(kh.MaKH, maVoucher, qty);
    setFeedback({ ok: res.ok, text: res.message });
  };

  const updateQty = (maVoucher: string, nextVal: number) => {
    setQtyMap({ ...qtyMap, [maVoucher]: Math.max(1, Math.min(10, nextVal)) });
  };

  return (
    <div className="mx-auto max-w-4xl space-y-6 pb-10">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <h1 className="text-2xl font-bold text-stone-900">
          Thông tin Hội viên & Đổi Voucher
        </h1>

        <select
          value={selectedKh}
          onChange={(e) => setSelectedKh(e.target.value)}
          className="rounded-xl border border-stone-300 bg-white px-3.5 py-2 text-sm font-medium text-stone-800"
        >
          {khachHangs.map((k) => (
            <option key={k.MaKH} value={k.MaKH}>
              {k.MaKH} — {k.Ho} {k.Ten}
            </option>
          ))}
        </select>
      </div>

      {feedback && (
        <div
          className={`flex items-center justify-between rounded-xl border px-4 py-3 text-sm font-medium ${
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

      {/* 1. Thẻ hội viên điện tử */}
      <section className="rounded-3xl bg-gradient-to-br from-stone-900 via-amber-950 to-amber-900 p-6 text-white shadow-md">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <div className="text-xs font-semibold uppercase tracking-wider text-amber-300">
              Thẻ Hội Viên Điện Tử
            </div>
            <div className="mt-1 text-2xl font-bold">
              {kh.Ho} {kh.Ten}
            </div>
            <div className="text-xs text-amber-200/80">{kh.Email}</div>
          </div>

          <span className="inline-flex items-center gap-1.5 rounded-full border border-amber-400/30 bg-amber-400/20 px-3.5 py-1.5 text-xs font-bold text-amber-200">
            <Award className="h-4 w-4" />
            Hạng {currentRank.TenHang}
          </span>
        </div>

        <div className="mt-6 grid grid-cols-2 gap-4 rounded-2xl bg-white/10 p-4">
          <div>
            <div className="text-xs text-amber-200">Điểm thưởng (đổi quà)</div>
            <div className="mt-1 text-3xl font-bold">{kh.DiemThuong}</div>
          </div>
          <div>
            <div className="text-xs text-amber-200">Điểm tích lũy (lên hạng)</div>
            <div className="mt-1 text-3xl font-bold">{kh.DiemTichLuy}</div>
          </div>
        </div>

        <div className="mt-5 space-y-2">
          <div className="flex flex-wrap justify-between gap-2 text-xs text-amber-100">
            <span>Chiết khấu đơn hàng: {currentRank.TiLeChietKhau}%</span>
            <span>
              {nextRank
                ? `Còn ${Math.max(0, nextRank.DiemTichLuyToiThieu - kh.DiemTichLuy)} điểm lên ${nextRank.TenHang}`
                : 'Đã đạt hạng cao nhất'}
            </span>
          </div>
          <div className="h-2.5 w-full overflow-hidden rounded-full bg-white/20">
            <div
              className="h-full rounded-full bg-amber-400 transition-all"
              style={{ width: `${progressPct}%` }}
            />
          </div>
        </div>
      </section>

      {/* 2. Trung tâm Đổi điểm lấy Voucher */}
      <section className="rounded-2xl border border-stone-200 bg-white p-5 shadow-2xs">
        <div className="mb-4 flex items-center gap-2">
          <span className="flex h-8 w-8 items-center justify-center rounded-full bg-orange-50 text-amber-600">
            <Gift className="h-4 w-4" />
          </span>
          <h2 className="text-base font-bold text-stone-900">Trung tâm Đổi điểm lấy Voucher</h2>
        </div>

        <div className="divide-y divide-stone-100">
          {vouchers.map((vc) => {
            const qty = qtyMap[vc.MaVoucher] ?? 1;
            const totalCost = vc.SoDiemCanDoi * qty;
            return (
              <div
                key={vc.MaVoucher}
                className="flex flex-wrap items-center justify-between gap-3 py-3.5 first:pt-0 last:pb-0"
              >
                <div className="min-w-0 flex-1">
                  <div className="font-semibold text-stone-900">{vc.TenVoucher}</div>
                  <div className="mt-0.5 text-xs text-stone-500">
                    Đơn tối thiểu {vc.DieuKienApDung.toLocaleString('vi-VN')}đ • Cần{' '}
                    <strong className="text-amber-800">{vc.SoDiemCanDoi} điểm</strong> / voucher
                  </div>
                </div>

                <div className="flex items-center gap-2.5">
                  <div className="flex items-center gap-1.5 rounded-xl border border-stone-200 bg-stone-50 px-1.5 py-1">
                    <button
                      type="button"
                      onClick={() => updateQty(vc.MaVoucher, qty - 1)}
                      className="flex h-6 w-6 items-center justify-center rounded-lg bg-white text-stone-700 shadow-2xs hover:bg-stone-100"
                      aria-label="Giảm số lượng"
                    >
                      <Minus className="h-3 w-3" />
                    </button>
                    <span className="w-6 text-center text-xs font-bold text-stone-800">{qty}</span>
                    <button
                      type="button"
                      onClick={() => updateQty(vc.MaVoucher, qty + 1)}
                      className="flex h-6 w-6 items-center justify-center rounded-lg bg-white text-stone-700 shadow-2xs hover:bg-stone-100"
                      aria-label="Tăng số lượng"
                    >
                      <Plus className="h-3 w-3" />
                    </button>
                  </div>

                  <button
                    onClick={() => handleRedeem(vc.MaVoucher)}
                    className="rounded-xl bg-amber-600 px-4 py-2 text-xs font-bold text-white shadow-2xs transition hover:bg-amber-700"
                  >
                    Đổi ngay ({totalCost} điểm)
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      </section>

      {/* 3. Ví Voucher của tôi */}
      <section className="rounded-2xl border border-stone-200 bg-white p-5 shadow-2xs">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-2">
            <span className="flex h-8 w-8 items-center justify-center rounded-full bg-orange-50 text-amber-600">
              <Ticket className="h-4 w-4" />
            </span>
            <h2 className="text-base font-bold text-stone-900">Ví Voucher của tôi</h2>
          </div>

          <div className="flex gap-1.5 rounded-xl bg-stone-100 p-1">
            <button
              onClick={() => setTab('ChuaSuDung')}
              className={`rounded-lg px-3 py-1 text-xs font-semibold transition ${
                tab === 'ChuaSuDung' ? 'bg-white text-stone-900 shadow-2xs' : 'text-stone-600'
              }`}
            >
              Chưa sử dụng
            </button>
            <button
              onClick={() => setTab('DaSuDung')}
              className={`rounded-lg px-3 py-1 text-xs font-semibold transition ${
                tab === 'DaSuDung' ? 'bg-white text-stone-900 shadow-2xs' : 'text-stone-600'
              }`}
            >
              Đã sử dụng
            </button>
          </div>
        </div>

        {myVouchers.length === 0 ? (
          <div className="py-8 text-center text-sm text-stone-500">
            Không có voucher nào trong mục này.
          </div>
        ) : (
          <div className="grid gap-3 sm:grid-cols-2">
            {myVouchers.map((vc) => {
              const info = vouchers.find((v) => v.MaVoucher === vc.MaVoucher);
              return (
                <div
                  key={`${vc.MaVoucher}-${vc.ID}`}
                  className="rounded-xl border border-dashed border-amber-300 bg-orange-50/40 p-4"
                >
                  <div className="flex items-center justify-between text-xs text-stone-500">
                    <span className="font-mono font-semibold text-amber-900">
                      {vc.MaVoucher} #{vc.ID}
                    </span>
                    <span>HSD: {vc.HanSuDung}</span>
                  </div>
                  <div className="mt-1.5 font-bold text-stone-900">
                    {info?.TenVoucher ?? vc.MaVoucher}
                  </div>
                  <div className="mt-1 text-xs text-stone-600">
                    Ngày nhận: {vc.NgayNhan}
                    {vc.MaDonHang ? ` • Dùng cho đơn ${vc.MaDonHang}` : ''}
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </section>
    </div>
  );
}
