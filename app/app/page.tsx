'use client';

import Link from 'next/link';

export default function HomePage() {

  const cards = [
    {
      href: '/quan-ly-san-pham',
      role: 'Phân hệ Quản lý',
      title: 'Quản lý Danh mục & Sản phẩm',
      desc: 'Hiển thị danh sách sản phẩm theo danh mục, tìm kiếm, thêm mới, chỉnh sửa và xóa sản phẩm.',
      color: 'border-amber-200 bg-amber-50/60',
      btn: 'bg-amber-800 hover:bg-amber-900 text-white',
    },
    {
      href: '/dat-hang',
      role: 'Phân hệ Khách hàng',
      title: 'Thực đơn, Giỏ hàng & Đặt hàng',
      desc: 'Chọn chi nhánh, thêm món vào giỏ, tăng/giảm số lượng, xóa món.',
      color: 'border-emerald-200 bg-emerald-50/60',
      btn: 'bg-emerald-700 hover:bg-emerald-800 text-white',
    },
    {
      href: '/hoi-vien',
      role: 'Phân hệ Khách hàng',
      title: 'Thông tin Hội viên & Đổi Voucher',
      desc: 'Xem hạng thành viên, tiến độ lên hạng, ví Voucher cá nhân và đổi điểm thưởng lấy Voucher.',
      color: 'border-sky-200 bg-sky-50/60',
      btn: 'bg-sky-700 hover:bg-sky-800 text-white',
    },
    {
      href: '/tim-chi-nhanh',
      role: 'Phân hệ Khách hàng',
      title: 'Tìm chi nhánh gần bạn',
      desc: 'Tìm cửa hàng còn món gần vị trí của bạn theo bán kính và xem trực tiếp trên bản đồ.',
      color: 'border-teal-200 bg-teal-50/60',
      btn: 'bg-teal-700 hover:bg-teal-800 text-white',
    },
  ];

  return (
    <div className="space-y-8">
      <section className="rounded-2xl border border-amber-200 bg-gradient-to-br from-amber-900 to-stone-900 p-6 text-white shadow-sm sm:p-8">
        <div className="max-w-5xl space-y-2">
          <span className="inline-block rounded-full bg-amber-500/20 px-3 py-1 text-xs font-semibold text-amber-200">
            BTL 2 — Hệ Cơ Sở Dữ Liệu (Nhóm 2)
          </span>
          <h1 className="text-2xl font-bold sm:text-3xl">
            Hệ thống Quản lý Đặt Đồ ăn & Thức uống Quán Cafe
          </h1>
        </div>
      </section>

      <section className="grid gap-5 md:grid-cols-2 lg:grid-cols-4">
        {cards.map((c) => (
          <div
            key={c.href}
            className={`flex flex-col justify-between rounded-2xl border p-5 shadow-xs ${c.color}`}
          >
            <div className="space-y-2.5">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span className="text-xs font-semibold text-stone-600">{c.role}</span>
              </div>
              <h2 className="text-lg font-bold text-stone-900">{c.title}</h2>
              <p className="text-sm leading-relaxed text-stone-600">{c.desc}</p>
            </div>
            <Link
              href={c.href}
              className={`mt-5 inline-flex items-center justify-center rounded-xl px-4 py-2.5 text-sm font-semibold transition ${c.btn}`}
            >
              Mở màn hình →
            </Link>
          </div>
        ))}
      </section>
    </div>
  );
}
