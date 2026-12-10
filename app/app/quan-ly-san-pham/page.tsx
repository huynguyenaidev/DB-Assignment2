'use client';

import { useState } from 'react';
import { Coffee } from 'lucide-react';
import { useDb } from '../lib/DbContext';
import { LoaiSanPham, SanPham } from '../lib/types';
import ProductImage from '../components/ProductImage';

const EMPTY_FORM: SanPham = {
  MaSanPham: '',
  size: 'M',
  TenSanPham: '',
  MoTa: '',
  GiaGiamThem: 0,
  Nhan: 'Mới',
  MaDanhMuc: 'DM01',
  MucGiaApDung: 35000,
  LoaiSP: 'DoUong',
  DungTich: 350,
  DinhLuong: 100,
  NgayNhap: '',
  HanSuDung: '',
  CachBaoQuan: '',
  TrongLuong: 30,
  HinhAnh: '',
};

export default function QuanLySanPhamPage() {
  const {
    loading,
    dbError,
    sanPhams,
    danhMucs,
    chiNhanhs,
    chiNhanhSanPhams,
    comboItems,
    spInsertSanPham,
    spUpdateSanPham,
    spDeleteSanPham,
    setBranchProductStatus,
  } = useDb();

  const [scope, setScope] = useState<string>('ALL_CHAIN');
  const [search, setSearch] = useState('');
  const [filterDm, setFilterDm] = useState('ALL');
  const [modalOpen, setModalOpen] = useState(false);
  const [editingKey, setEditingKey] = useState<{ MaSanPham: string; size: string } | null>(null);
  const [originalHinhAnh, setOriginalHinhAnh] = useState<string>('');
  const [form, setForm] = useState<SanPham>(EMPTY_FORM);
  const [submitting, setSubmitting] = useState(false);
  const [feedback, setFeedback] = useState<{ ok: boolean; text: string } | null>(null);

  const filtered = sanPhams.filter((sp) => {
    const matchDm = filterDm === 'ALL' || sp.MaDanhMuc === filterDm;
    const q = search.trim().toLowerCase();
    const matchQ =
      !q ||
      sp.MaSanPham.toLowerCase().includes(q) ||
      sp.TenSanPham.toLowerCase().includes(q) ||
      sp.Nhan.toLowerCase().includes(q);
    return matchDm && matchQ;
  });

  const openCreate = () => {
    setEditingKey(null);
    setOriginalHinhAnh('');
    setForm(EMPTY_FORM);
    setModalOpen(true);
  };

  const openEdit = (sp: SanPham) => {
    setEditingKey({ MaSanPham: sp.MaSanPham, size: sp.size });
    setOriginalHinhAnh(sp.HinhAnh ?? '');
    setForm({ ...sp, HinhAnh: sp.HinhAnh ?? '' });
    setModalOpen(true);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (submitting) return;
    setSubmitting(true);
    try {
      const res = editingKey
        ? await spUpdateSanPham({ ...form, OldHinhAnh: originalHinhAnh })
        : await spInsertSanPham(form);
      setFeedback({ ok: res.ok, text: res.message });
      if (res.ok) setModalOpen(false);
    } finally {
      setSubmitting(false);
    }
  };

  const handleDelete = async (MaSanPham: string, size: string) => {
    if (submitting) return;
    setSubmitting(true);
    try {
      const res = await spDeleteSanPham(MaSanPham, size);
      setFeedback({ ok: res.ok, text: res.message });
    } finally {
      setSubmitting(false);
    }
  };

  const getDanhMucName = (ma: string) =>
    danhMucs.find((d) => d.MaDanhMuc === ma)?.TenDanhMuc ?? ma;

  const selectedDanhMuc =
    filterDm !== 'ALL' ? danhMucs.find((d) => d.MaDanhMuc === filterDm) ?? null : null;

  const getComboComponents = (maCombo: string, sizeCombo: string) =>
    comboItems
      .filter((c) => c.MaCombo === maCombo && c.sizeCombo === sizeCombo)
      .map((c) => {
        const sp = sanPhams.find(
          (item) => item.MaSanPham === c.MaSanPham && item.size === c.sizeSanPham
        );
        return `${c.SoLuong}x ${sp ? sp.TenSanPham : c.MaSanPham} (${c.sizeSanPham})`;
      });

  const getBranchStatus = (maSp: string, size: string): 'ConMon' | 'TamHet' | 'KhongBan' => {
    const found = chiNhanhSanPhams.find(
      (c) => c.MaChiNhanh === scope && c.MaSanPham === maSp && c.size === size
    );
    return found ? found.TrangThai : 'KhongBan';
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="mt-1 text-2xl font-bold text-stone-900">
            Quản lý Danh mục & Sản phẩm
          </h1>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <select
            value={scope}
            onChange={(e) => setScope(e.target.value)}
            className="rounded-xl border border-amber-300 bg-amber-50/70 px-3.5 py-2.5 text-sm font-semibold text-amber-950 focus:border-amber-700 focus:outline-none"
          >
            <option value="ALL_CHAIN">Thực đơn chung (Toàn chuỗi)</option>
            {chiNhanhs.map((cn) => (
              <option key={cn.MaChiNhanh} value={cn.MaChiNhanh}>
                Chi nhánh: {cn.TenChiNhanh}
              </option>
            ))}
          </select>

          {scope === 'ALL_CHAIN' && (
            <button
              onClick={openCreate}
              className="rounded-xl bg-amber-800 px-4 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-amber-900"
            >
              + Thêm món mới
            </button>
          )}
        </div>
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

      {/* Bộ lọc & tìm kiếm */}
      <div className="space-y-2 rounded-2xl border border-stone-200 bg-white p-4 shadow-2xs">
        <div className="flex flex-wrap items-center gap-3">
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Tìm theo mã SP, tên món, nhãn..."
            className="min-w-[220px] flex-1 rounded-xl border border-stone-300 px-3.5 py-2 text-sm focus:border-amber-700 focus:outline-none"
          />
          <select
            value={filterDm}
            onChange={(e) => setFilterDm(e.target.value)}
            className="rounded-xl border border-stone-300 bg-white px-3.5 py-2 text-sm focus:border-amber-700 focus:outline-none"
          >
            <option value="ALL">Tất cả danh mục ({sanPhams.length})</option>
            {danhMucs.map((dm) => (
              <option key={dm.MaDanhMuc} value={dm.MaDanhMuc}>
                {dm.TenDanhMuc}
              </option>
            ))}
          </select>
        </div>
        {selectedDanhMuc?.MoTa && (
          <div className="text-xs text-stone-500">
            <strong className="text-stone-700">{selectedDanhMuc.TenDanhMuc}:</strong>{' '}
            {selectedDanhMuc.MoTa}
          </div>
        )}
      </div>

      {/* Bảng danh sách sản phẩm */}
      <div className="overflow-hidden rounded-2xl border border-stone-200 bg-white shadow-2xs">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-sm">
            <thead className="border-b border-stone-200 bg-stone-50 text-xs font-semibold uppercase text-stone-600">
              <tr>
                <th className="px-4 py-3">Mã SP</th>
                <th className="px-4 py-3">Size</th>
                <th className="px-4 py-3">Tên sản phẩm</th>
                <th className="px-4 py-3">Danh mục</th>
                <th className="px-4 py-3">Loại</th>
                <th className="px-4 py-3 text-right">Giá niêm yết</th>
                <th className="px-4 py-3 text-right">Giảm thêm</th>
                <th className="px-4 py-3">Nhãn</th>
                <th className="px-4 py-3 text-right">
                  {scope === 'ALL_CHAIN' ? 'Thao tác' : 'Trạng thái tại chi nhánh'}
                </th>
              </tr>
            </thead>
            <tbody className="divide-y divide-stone-100">
              {filtered.map((sp) => (
                <tr key={`${sp.MaSanPham}-${sp.size}`} className="hover:bg-amber-50/40">
                  <td className="px-4 py-3 font-mono font-semibold text-stone-800">
                    {sp.MaSanPham}
                  </td>
                  <td className="px-4 py-3">
                    <span className="rounded bg-stone-100 px-2 py-0.5 text-xs font-semibold text-stone-700">
                      {sp.size}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-3">
                      <div className="flex h-10 w-10 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-orange-50 text-amber-700">
                        <ProductImage
                          src={sp.HinhAnh}
                          alt={sp.TenSanPham}
                          fallback={<Coffee className="h-4 w-4" />}
                        />
                      </div>
                      <div className="min-w-0">
                        <div className="font-semibold text-stone-900">{sp.TenSanPham}</div>
                        <div className="line-clamp-1 text-xs text-stone-500">{sp.MoTa}</div>
                      </div>
                    </div>
                  </td>
                  <td className="px-4 py-3 text-stone-700">{getDanhMucName(sp.MaDanhMuc)}</td>
                  <td className="px-4 py-3 text-xs text-stone-600">
                    <div className="font-semibold text-stone-800">{sp.LoaiSP}</div>
                    {sp.LoaiSP === 'DoUong' && sp.DungTich ? (
                      <div className="text-[11px] text-stone-500">{sp.DungTich} ml</div>
                    ) : null}
                    {sp.LoaiSP === 'DoAn' && (
                      <div
                        className="text-[11px] text-stone-500"
                        title={sp.CachBaoQuan ?? undefined}
                      >
                        {sp.DinhLuong ? `${sp.DinhLuong}g` : ''}
                        {sp.HanSuDung ? ` • HSD ${sp.HanSuDung}` : ''}
                      </div>
                    )}
                    {sp.LoaiSP === 'Topping' && sp.TrongLuong ? (
                      <div className="text-[11px] text-stone-500">{sp.TrongLuong}g</div>
                    ) : null}
                    {sp.LoaiSP === 'Combo' && (
                      <div
                        className="max-w-[180px] truncate text-[11px] text-stone-500"
                        title={getComboComponents(sp.MaSanPham, sp.size).join(', ')}
                      >
                        {getComboComponents(sp.MaSanPham, sp.size).join(' + ') || 'Gói combo'}
                      </div>
                    )}
                  </td>
                  <td className="px-4 py-3 text-right font-medium text-stone-900">
                    {sp.MucGiaApDung.toLocaleString('vi-VN')}đ
                  </td>
                  <td className="px-4 py-3 text-right text-rose-600">
                    {sp.GiaGiamThem > 0 ? `-${sp.GiaGiamThem.toLocaleString('vi-VN')}đ` : '—'}
                  </td>
                  <td className="px-4 py-3">
                    {sp.Nhan && (
                      <span className="rounded-full bg-amber-100 px-2.5 py-0.5 text-xs font-medium text-amber-800">
                        {sp.Nhan}
                      </span>
                    )}
                  </td>
                  <td className="px-4 py-3 text-right">
                    {scope === 'ALL_CHAIN' ? (
                      <div className="inline-flex gap-2">
                        <button
                          onClick={() => openEdit(sp)}
                          className="rounded-lg border border-stone-200 px-2.5 py-1 text-xs font-medium text-stone-700 hover:bg-stone-100"
                        >
                          Sửa
                        </button>
                        <button
                          onClick={() => handleDelete(sp.MaSanPham, sp.size)}
                          className="rounded-lg border border-rose-200 px-2.5 py-1 text-xs font-medium text-rose-700 hover:bg-rose-50"
                        >
                          Xóa
                        </button>
                      </div>
                    ) : (
                      (() => {
                        const st = getBranchStatus(sp.MaSanPham, sp.size);
                        return (
                          <select
                            value={st}
                            onChange={async (e) => {
                              const res = await setBranchProductStatus(
                                scope,
                                sp.MaSanPham,
                                sp.size,
                                e.target.value as 'ConMon' | 'TamHet' | 'KhongBan'
                              );
                              setFeedback({ ok: res.ok, text: res.message });
                            }}
                            className={`rounded-lg border px-2.5 py-1 text-xs font-semibold focus:outline-none ${
                              st === 'ConMon'
                                ? 'border-emerald-300 bg-emerald-50 text-emerald-800'
                                : st === 'TamHet'
                                ? 'border-amber-300 bg-amber-50 text-amber-800'
                                : 'border-stone-200 bg-stone-100 text-stone-500'
                            }`}
                          >
                            <option value="ConMon">Đang bán</option>
                            <option value="TamHet">Tạm hết</option>
                            <option value="KhongBan">Không bán</option>
                          </select>
                        );
                      })()
                    )}
                  </td>
                </tr>
              ))}
              {filtered.length === 0 && (
                <tr>
                  <td colSpan={9} className="px-4 py-8 text-center text-stone-500">
                    {loading ? 'Đang tải dữ liệu từ SQL Server...' : 'Không tìm thấy sản phẩm nào phù hợp.'}
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Modal Thêm / Sửa */}
      {modalOpen && (
        <div className="fixed inset-0 z-40 flex items-center justify-center bg-black/40 p-4">
          <div className="max-h-[90vh] w-full max-w-lg overflow-y-auto rounded-2xl bg-white p-6 shadow-xl">
            <h2 className="text-lg font-bold text-stone-900">
              {editingKey
                ? `Cập nhật Sản phẩm (${editingKey.MaSanPham} - ${editingKey.size})`
                : 'Thêm Sản phẩm mới'}
            </h2>
            <form onSubmit={handleSubmit} className="mt-4 space-y-3.5 text-sm">
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">
                    Mã sản phẩm *
                  </label>
                  <input
                    type="text"
                    disabled={!!editingKey}
                    value={form.MaSanPham}
                    onChange={(e) => setForm({ ...form, MaSanPham: e.target.value })}
                    placeholder="VD: SP06"
                    className="w-full rounded-xl border border-stone-300 px-3 py-2 disabled:bg-stone-100"
                    required
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">Size *</label>
                  <select
                    disabled={!!editingKey}
                    value={form.size}
                    onChange={(e) => setForm({ ...form, size: e.target.value })}
                    className="w-full rounded-xl border border-stone-300 bg-white px-3 py-2 disabled:bg-stone-100"
                  >
                    <option value="S">S</option>
                    <option value="M">M</option>
                    <option value="L">L</option>
                    <option value="Standard">Standard</option>
                  </select>
                </div>
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-stone-600">
                  Tên sản phẩm *
                </label>
                <input
                  type="text"
                  value={form.TenSanPham}
                  onChange={(e) => setForm({ ...form, TenSanPham: e.target.value })}
                  placeholder="VD: Bạc Xỉu Đá"
                  className="w-full rounded-xl border border-stone-300 px-3 py-2"
                  required
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">
                    Danh mục
                  </label>
                  <select
                    value={form.MaDanhMuc}
                    onChange={(e) => setForm({ ...form, MaDanhMuc: e.target.value })}
                    className="w-full rounded-xl border border-stone-300 bg-white px-3 py-2"
                  >
                    {danhMucs.map((d) => (
                      <option key={d.MaDanhMuc} value={d.MaDanhMuc}>
                        {d.TenDanhMuc}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">
                    Loại sản phẩm
                  </label>
                  <select
                    disabled={!!editingKey}
                    value={form.LoaiSP}
                    onChange={(e) =>
                      setForm({ ...form, LoaiSP: e.target.value as LoaiSanPham })
                    }
                    className="w-full rounded-xl border border-stone-300 bg-white px-3 py-2 disabled:bg-stone-100"
                  >
                    <option value="DoUong">Thức uống (DoUong)</option>
                    <option value="DoAn">Đồ ăn (DoAn)</option>
                    <option value="Topping">Topping</option>
                    <option value="Combo">Combo</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-3 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">
                    Giá bán (đ)
                  </label>
                  <input
                    type="number"
                    value={form.MucGiaApDung}
                    onChange={(e) =>
                      setForm({ ...form, MucGiaApDung: Number(e.target.value) })
                    }
                    className="w-full rounded-xl border border-stone-300 px-3 py-2"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">
                    Giảm thêm (đ)
                  </label>
                  <input
                    type="number"
                    value={form.GiaGiamThem}
                    onChange={(e) =>
                      setForm({ ...form, GiaGiamThem: Number(e.target.value) })
                    }
                    className="w-full rounded-xl border border-stone-300 px-3 py-2"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">Nhãn</label>
                  <input
                    type="text"
                    value={form.Nhan}
                    onChange={(e) => setForm({ ...form, Nhan: e.target.value })}
                    placeholder="Bán chạy..."
                    className="w-full rounded-xl border border-stone-300 px-3 py-2"
                  />
                </div>
              </div>

              {!editingKey && form.LoaiSP === 'DoUong' && (
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">
                    Dung tích (ml) *
                  </label>
                  <input
                    type="number"
                    value={form.DungTich ?? 350}
                    onChange={(e) => setForm({ ...form, DungTich: Number(e.target.value) })}
                    className="w-full rounded-xl border border-stone-300 px-3 py-2"
                  />
                </div>
              )}

              {!editingKey && form.LoaiSP === 'DoAn' && (
                <div className="space-y-3 rounded-xl border border-stone-200 bg-stone-50/70 p-3">
                  <div className="grid grid-cols-3 gap-2.5">
                    <div>
                      <label className="mb-1 block text-xs font-semibold text-stone-600">
                        Định lượng (g) *
                      </label>
                      <input
                        type="number"
                        value={form.DinhLuong ?? 100}
                        onChange={(e) =>
                          setForm({ ...form, DinhLuong: Number(e.target.value) })
                        }
                        className="w-full rounded-xl border border-stone-300 bg-white px-3 py-2"
                      />
                    </div>
                    <div>
                      <label className="mb-1 block text-xs font-semibold text-stone-600">
                        Ngày nhập
                      </label>
                      <input
                        type="date"
                        value={form.NgayNhap ?? ''}
                        onChange={(e) => setForm({ ...form, NgayNhap: e.target.value })}
                        className="w-full rounded-xl border border-stone-300 bg-white px-2.5 py-2 text-xs"
                      />
                    </div>
                    <div>
                      <label className="mb-1 block text-xs font-semibold text-stone-600">
                        Hạn sử dụng
                      </label>
                      <input
                        type="date"
                        value={form.HanSuDung ?? ''}
                        onChange={(e) => setForm({ ...form, HanSuDung: e.target.value })}
                        className="w-full rounded-xl border border-stone-300 bg-white px-2.5 py-2 text-xs"
                      />
                    </div>
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-stone-600">
                      Cách bảo quản
                    </label>
                    <input
                      type="text"
                      value={form.CachBaoQuan ?? ''}
                      onChange={(e) => setForm({ ...form, CachBaoQuan: e.target.value })}
                      placeholder="VD: Bảo quản lạnh 2-6 độ C"
                      className="w-full rounded-xl border border-stone-300 bg-white px-3 py-2"
                    />
                  </div>
                </div>
              )}

              {!editingKey && form.LoaiSP === 'Topping' && (
                <div>
                  <label className="mb-1 block text-xs font-semibold text-stone-600">
                    Trọng lượng (g) *
                  </label>
                  <input
                    type="number"
                    value={form.TrongLuong ?? 30}
                    onChange={(e) => setForm({ ...form, TrongLuong: Number(e.target.value) })}
                    className="w-full rounded-xl border border-stone-300 px-3 py-2"
                  />
                </div>
              )}

              <div>
                <label className="mb-1 block text-xs font-semibold text-stone-600">
                  URL hình ảnh (HinhAnh_SanPham)
                </label>
                <div className="flex items-center gap-3">
                  <div className="flex h-12 w-12 shrink-0 items-center justify-center overflow-hidden rounded-xl border border-stone-200 bg-orange-50 text-amber-700">
                    <ProductImage
                      src={form.HinhAnh}
                      alt={form.TenSanPham || 'Preview'}
                      fallback={<Coffee className="h-5 w-5" />}
                    />
                  </div>
                  <input
                    type="url"
                    value={form.HinhAnh ?? ''}
                    onChange={(e) => setForm({ ...form, HinhAnh: e.target.value })}
                    placeholder="https://images.unsplash.com/..."
                    className="flex-1 rounded-xl border border-stone-300 px-3 py-2 text-sm"
                  />
                </div>
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-stone-600">Mô tả</label>
                <textarea
                  rows={2}
                  value={form.MoTa}
                  onChange={(e) => setForm({ ...form, MoTa: e.target.value })}
                  className="w-full rounded-xl border border-stone-300 px-3 py-2"
                />
              </div>

              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setModalOpen(false)}
                  className="rounded-xl border border-stone-300 px-4 py-2 font-medium text-stone-700 hover:bg-stone-50"
                >
                  Hủy
                </button>
                <button
                  type="submit"
                  disabled={submitting}
                  className="rounded-xl bg-amber-800 px-4 py-2 font-semibold text-white hover:bg-amber-900 disabled:opacity-60"
                >
                  {submitting ? 'Đang xử lý...' : editingKey ? 'Lưu cập nhật' : 'Thêm sản phẩm'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
