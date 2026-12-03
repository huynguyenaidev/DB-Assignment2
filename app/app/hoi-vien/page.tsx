'use client';

import { useState } from 'react';
import { useDb } from '../lib/DbContext';

export default function HoiVienPage() {
  const {
    khachHangs,
    hangHoiViens,
    vouchers,
    voucherCaNhans,
    spDoiDiemVaNangHang,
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
    const res = spDoiDiemVaNangHang(kh.MaKH, maVoucher, qty);
    setFeedback({ ok: res.ok, text: res.message });
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="mt-1 text-2xl font-bold text-stone-900">
            Thông tin Hội viên & Đổi Voucher
          </h1>
        </div>

        <select
          value={selectedKh}
          onChange={(e) => setSelectedKh(e.target.value)}
          className="rounded-xl border border-stone-300 bg-white px-3.5 py-2 text-sm font-medium"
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

      {/* Thẻ hội viên điện tử */}
      <div className="grid gap-5 md:grid-cols-12">
        <div className="rounded-2xl bg-gradient-to-br from-stone-900 via-amber-950 to-amber-900 p-6 text-white shadow-md md:col-span-5">
          <div className="flex items-start justify-between">
            <div>
              <div className="text-xs uppercase tracking-wider text-amber-300">
                Thẻ Hội Viên Điện Tử
              </div>
              <div className="mt-1 text-xl font-bold">
                {kh.Ho} {kh.Ten}
              </div>
              <div className="text-xs text-amber-200/80">{kh.Email}</div>
            </div>
            <span className="rounded-full bg-amber-400/20 px-3 py-1 text-xs font-bold text-amber-200 border border-amber-400/30">
              Hạng {currentRank.TenHang}
            </span>
          </div>

          <div className="mt-6 grid grid-cols-2 gap-3 rounded-xl bg-white/10 p-3.5">
            <div>
              <div className="text-xs text-amber-200">Điểm thưởng (đổi quà)</div>
              <div className="mt-0.5 text-2xl font-bold">{kh.DiemThuong}</div>
            </div>
            <div>
              <div className="text-xs text-amber-200">Điểm tích lũy (lên hạng)</div>
              <div className="mt-0.5 text-2xl font-bold">{kh.DiemTichLuy}</div>
            </div>
          </div>

          <div className="mt-4 space-y-1.5">
            <div className="flex justify-between text-xs text-amber-100">
              <span>Chiết khấu đơn hàng: {currentRank.TiLeChietKhau}%</span>
              <span>
                {nextRank
                  ? `Còn ${Math.max(0, nextRank.DiemTichLuyToiThieu - kh.DiemTichLuy)} điểm lên ${nextRank.TenHang}`
                  : 'Đã đạt hạng cao nhất'}
              </span>
            </div>
            <div className="h-2 w-full overflow-hidden rounded-full bg-white/20">
              <div
                className="h-full rounded-full bg-amber-400 transition-all"
                style={{ width: `${progressPct}%` }}
              />
            </div>
          </div>
        </div>

        {/* Trung tâm đổi quà */}
        <div className="space-y-3 rounded-2xl border border-stone-200 bg-white p-5 shadow-2xs md:col-span-7">
          <h2 className="text-base font-bold text-stone-900">Trung tâm Đổi điểm lấy Voucher</h2>
          <div className="space-y-3">
            {vouchers.map((vc) => {
              const qty = qtyMap[vc.MaVoucher] ?? 1;
              return (
                <div
                  key={vc.MaVoucher}
                  className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-stone-200 p-3.5 hover:border-amber-300"
                >
                  <div>
                    <div className="font-semibold text-stone-900">{vc.TenVoucher}</div>
                    <div className="mt-0.5 text-xs text-stone-500">
                      Đơn tối thiểu {vc.DieuKienApDung.toLocaleString('vi-VN')}đ • Cần{' '}
                      <strong className="text-amber-800">{vc.SoDiemCanDoi} điểm</strong> / voucher
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <input
                      type="number"
                      min={1}
                      max={10}
                      value={qty}
                      onChange={(e) =>
                        setQtyMap({ ...qtyMap, [vc.MaVoucher]: Math.max(1, Number(e.target.value)) })
                      }
                      className="w-16 rounded-lg border border-stone-300 px-2 py-1.5 text-center text-sm"
                    />
                    <button
                      onClick={() => handleRedeem(vc.MaVoucher)}
                      className="rounded-xl bg-sky-700 px-3.5 py-1.5 text-xs font-semibold text-white hover:bg-sky-800"
                    >
                      Đổi ngay ({vc.SoDiemCanDoi * qty}đ)
                    </button>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </div>

      {/* Ví Voucher cá nhân */}
      <div className="rounded-2xl border border-stone-200 bg-white p-5 shadow-2xs">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
          <h2 className="text-base font-bold text-stone-900">Ví Voucher của tôi</h2>
          <div className="flex gap-1.5 rounded-xl bg-stone-100 p-1">
            <button
              onClick={() => setTab('ChuaSuDung')}
              className={`rounded-lg px-3 py-1 text-xs font-semibold ${
                tab === 'ChuaSuDung' ? 'bg-white text-stone-900 shadow-2xs' : 'text-stone-600'
              }`}
            >
              Chưa sử dụng
            </button>
            <button
              onClick={() => setTab('DaSuDung')}
              className={`rounded-lg px-3 py-1 text-xs font-semibold ${
                tab === 'DaSuDung' ? 'bg-white text-stone-900 shadow-2xs' : 'text-stone-600'
              }`}
            >
              Đã sử dụng
            </button>
          </div>
        </div>

        {myVouchers.length === 0 ? (
          <div className="py-6 text-center text-sm text-stone-500">
            Không có voucher nào trong mục này.
          </div>
        ) : (
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {myVouchers.map((vc) => {
              const info = vouchers.find((v) => v.MaVoucher === vc.MaVoucher);
              return (
                <div
                  key={`${vc.MaVoucher}-${vc.ID}`}
                  className="rounded-xl border border-dashed border-amber-300 bg-amber-50/40 p-3.5"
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
      </div>
    </div>
  );
}
