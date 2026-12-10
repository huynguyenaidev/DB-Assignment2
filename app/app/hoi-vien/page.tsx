'use client';

import { useEffect, useState } from 'react';
import { Award, BarChart3, Gift, Minus, Plus, Ticket } from 'lucide-react';
import { useDb } from '../lib/DbContext';
import { BaoCaoHoatDongResult } from '../lib/types';

export default function HoiVienPage() {
  const {
    loading,
    dbError,
    khachHangs,
    hangHoiViens,
    vouchers,
    voucherCaNhans,
    spDoiDiemLayVoucher,
    spBaoCaoHoatDongHoiVien,
    fetchMemberDetails,
    getCurrentRank,
  } = useDb();

  const [selectedKh, setSelectedKh] = useState('KH01');
  const [qtyMap, setQtyMap] = useState<Record<string, number>>({});
  const [tab, setTab] = useState<'ChuaSuDung' | 'DaSuDung' | 'HetHan'>('ChuaSuDung');
  const [availableVoucherCount, setAvailableVoucherCount] = useState<number | null>(null);
  const [redeeming, setRedeeming] = useState(false);
  const [feedback, setFeedback] = useState<{ ok: boolean; text: string } | null>(null);

  // Báo cáo hoạt động hội viên (Thủ tục 2.3.b: dbo.sp_BaoCaoHoatDongHoiVien)
  const [tuNgay, setTuNgay] = useState('2026-01-01');
  const [denNgay, setDenNgay] = useState('2026-12-31');
  const [loadingReport, setLoadingReport] = useState(false);
  const [report, setReport] = useState<BaoCaoHoatDongResult | null>(null);
  const [reportError, setReportError] = useState<string | null>(null);

  // Gọi API /api/hoi-vien?maKH=... (Câu 5, Câu 2 & Chỉ mục 1)
  useEffect(() => {
    if (!selectedKh || loading) return;
    let cancelled = false;
    void fetchMemberDetails(selectedKh).then((res) => {
      if (!cancelled) {
        setAvailableVoucherCount(res ? res.availableCount : null);
      }
    });
    return () => {
      cancelled = true;
    };
  }, [selectedKh, voucherCaNhans, loading, fetchMemberDetails]);

  const kh = khachHangs.find((k) => k.MaKH === selectedKh) ?? khachHangs[0] ?? null;

  if (loading && !kh) {
    return (
      <div className="mx-auto max-w-4xl py-16 text-center text-sm text-stone-500">
        Đang tải thông tin hội viên từ SQL Server...
      </div>
    );
  }

  if (!kh) {
    return (
      <div className="mx-auto max-w-4xl space-y-4 py-10">
        <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-sm font-medium text-rose-800">
          {dbError
            ? `Lỗi kết nối SQL Server: ${dbError}`
            : 'Chưa có dữ liệu khách hàng trong AssignmentDB.'}
        </div>
      </div>
    );
  }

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

  const handleRedeem = async (maVoucher: string) => {
    if (redeeming) return;
    setRedeeming(true);
    try {
      const qty = qtyMap[maVoucher] ?? 1;
      const res = await spDoiDiemLayVoucher(kh.MaKH, maVoucher, qty);
      setFeedback({ ok: res.ok, text: res.message });
    } finally {
      setRedeeming(false);
    }
  };

  const handleFetchReport = async (e: React.FormEvent) => {
    e.preventDefault();
    if (loadingReport) return;
    setLoadingReport(true);
    setReportError(null);
    try {
      const res = await spBaoCaoHoatDongHoiVien(kh.MaKH, tuNgay, denNgay);
      if (!res.ok || !res.data) {
        setReport(null);
        setReportError(res.message);
      } else {
        setReport(res.data);
      }
    } finally {
      setLoadingReport(false);
    }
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
          value={kh.MaKH}
          onChange={(e) => {
            setSelectedKh(e.target.value);
            setReport(null);
            setReportError(null);
          }}
          className="rounded-xl border border-stone-300 bg-white px-3.5 py-2 text-sm font-medium text-stone-800"
        >
          {khachHangs.map((k) => (
            <option key={k.MaKH} value={k.MaKH}>
              {k.MaKH} — {k.Ho} {k.Ten}
            </option>
          ))}
        </select>
      </div>

      {dbError && (
        <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-sm font-medium text-rose-800">
          Lỗi kết nối SQL Server: {dbError}
        </div>
      )}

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

      {/* 2. Trung tâm Đổi điểm lấy Voucher (Thủ tục 2.3.a: sp_DoiDiemLayVoucher) */}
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
                    disabled={redeeming}
                    onClick={() => void handleRedeem(vc.MaVoucher)}
                    className="rounded-xl bg-amber-600 px-4 py-2 text-xs font-bold text-white shadow-2xs transition hover:bg-amber-700 disabled:opacity-60"
                  >
                    {redeeming ? 'Đang đổi...' : `Đổi ngay (${totalCost} điểm)`}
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
            <h2 className="text-base font-bold text-stone-900">
              Ví Voucher của tôi
              {availableVoucherCount !== null && (
                <span className="ml-2 rounded-full bg-emerald-50 px-2.5 py-0.5 text-xs font-semibold text-emerald-700">
                  {availableVoucherCount} khả dụng còn hạn
                </span>
              )}
            </h2>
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
            <button
              onClick={() => setTab('HetHan')}
              className={`rounded-lg px-3 py-1 text-xs font-semibold transition ${
                tab === 'HetHan' ? 'bg-white text-stone-900 shadow-2xs' : 'text-stone-600'
              }`}
            >
              Hết hạn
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

      {/* 4. Báo cáo hoạt động hội viên theo kỳ (Thủ tục 2.3.b: sp_BaoCaoHoatDongHoiVien) */}
      <section className="rounded-2xl border border-stone-200 bg-white p-5 shadow-2xs">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-2">
            <span className="flex h-8 w-8 items-center justify-center rounded-full bg-sky-50 text-sky-700">
              <BarChart3 className="h-4 w-4" />
            </span>
            <h2 className="text-base font-bold text-stone-900">
              Báo cáo hoạt động & Chi tiêu theo kỳ
            </h2>
          </div>

          <form onSubmit={(e) => void handleFetchReport(e)} className="flex flex-wrap items-center gap-2 text-xs">
            <input
              type="date"
              value={tuNgay}
              onChange={(e) => setTuNgay(e.target.value)}
              className="rounded-lg border border-stone-300 px-2.5 py-1.5 text-stone-800"
            />
            <span className="text-stone-400">→</span>
            <input
              type="date"
              value={denNgay}
              onChange={(e) => setDenNgay(e.target.value)}
              className="rounded-lg border border-stone-300 px-2.5 py-1.5 text-stone-800"
            />
            <button
              type="submit"
              disabled={loadingReport}
              className="rounded-lg bg-sky-700 px-3.5 py-1.5 font-semibold text-white hover:bg-sky-800 disabled:opacity-60"
            >
              {loadingReport ? 'Đang tổng hợp...' : 'Xem báo cáo'}
            </button>
          </form>
        </div>

        {reportError && (
          <div className="mb-3 rounded-xl border border-rose-200 bg-rose-50 px-3.5 py-2.5 text-xs font-medium text-rose-800">
            {reportError}
          </div>
        )}

        {report?.tongHopKy ? (
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
              <div className="rounded-xl border border-stone-100 bg-stone-50 p-3">
                <div className="text-[11px] text-stone-500">Đơn đã thanh toán</div>
                <div className="mt-0.5 text-lg font-bold text-stone-900">
                  {report.tongHopKy.TongSoDonDaThanhToan} ({report.tongHopKy.TongSoLuongMon} món)
                </div>
              </div>
              <div className="rounded-xl border border-stone-100 bg-stone-50 p-3">
                <div className="text-[11px] text-stone-500">Tổng tiền hàng</div>
                <div className="mt-0.5 text-lg font-bold text-stone-900">
                  {Number(report.tongHopKy.TongTienHang).toLocaleString('vi-VN')}đ
                </div>
              </div>
              <div className="rounded-xl border border-stone-100 bg-stone-50 p-3">
                <div className="text-[11px] text-stone-500">Tiền thực trả</div>
                <div className="mt-0.5 text-lg font-bold text-emerald-700">
                  {Number(report.tongHopKy.TongTienThucTra).toLocaleString('vi-VN')}đ
                </div>
              </div>
              <div className="rounded-xl border border-sky-100 bg-sky-50/70 p-3">
                <div className="text-[11px] text-sky-700">Xếp loại trong kỳ</div>
                <div className="mt-0.5 text-sm font-bold text-sky-900">
                  {report.tongHopKy.XepLoaiHoatDong}
                </div>
                <div className="text-[11px] text-sky-700">
                  +{report.tongHopKy.TongDiemTichLuyTrongKy} điểm tích lũy
                </div>
              </div>
            </div>

            {report.chiTietDon.length > 0 && (
              <div className="overflow-x-auto rounded-xl border border-stone-200">
                <table className="w-full text-left text-xs">
                  <thead className="border-b border-stone-200 bg-stone-50 font-semibold text-stone-600">
                    <tr>
                      <th className="px-3 py-2">Mã đơn</th>
                      <th className="px-3 py-2">Chi nhánh</th>
                      <th className="px-3 py-2 text-right">SL món</th>
                      <th className="px-3 py-2 text-right">Tiền hàng</th>
                      <th className="px-3 py-2 text-right">Giảm hạng</th>
                      <th className="px-3 py-2 text-right">Giảm VC</th>
                      <th className="px-3 py-2 text-right">Thực trả</th>
                      <th className="px-3 py-2">Phân loại</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-stone-100">
                    {report.chiTietDon.map((d) => {
                      const tienGiamHang = Math.max(
                        0,
                        Number(d.TongTienHang) - Number(d.TienGiamVoucher) - Number(d.TienThucTra)
                      );
                      return (
                        <tr key={d.MaDonHang}>
                          <td className="px-3 py-2 font-mono font-semibold text-stone-800">
                            {d.MaDonHang}
                          </td>
                          <td className="px-3 py-2 text-stone-700">{d.TenChiNhanh}</td>
                          <td className="px-3 py-2 text-right">{d.SoLuongMon}</td>
                          <td className="px-3 py-2 text-right">
                            {Number(d.TongTienHang).toLocaleString('vi-VN')}đ
                          </td>
                          <td className="px-3 py-2 text-right text-amber-700">
                            {tienGiamHang > 0
                              ? `-${tienGiamHang.toLocaleString('vi-VN')}đ`
                              : '—'}
                          </td>
                          <td className="px-3 py-2 text-right text-rose-600">
                            {Number(d.TienGiamVoucher) > 0
                              ? `-${Number(d.TienGiamVoucher).toLocaleString('vi-VN')}đ`
                              : '—'}
                          </td>
                          <td className="px-3 py-2 text-right font-semibold text-emerald-700">
                            {Number(d.TienThucTra).toLocaleString('vi-VN')}đ
                          </td>
                          <td className="px-3 py-2">
                            <span className="rounded-full bg-stone-100 px-2 py-0.5 font-medium text-stone-700">
                              {d.PhanLoaiDon}
                            </span>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        ) : (
          <div className="py-4 text-center text-xs text-stone-500">
            Chọn khoảng ngày và bấm <strong>Xem báo cáo</strong> để chạy thủ tục{' '}
            <code className="font-mono">dbo.sp_BaoCaoHoatDongHoiVien</code>.
          </div>
        )}
      </section>
    </div>
  );
}
