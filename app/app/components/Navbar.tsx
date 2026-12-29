'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useState } from 'react';
import { useDb } from '../lib/DbContext';

const NAV_ITEMS = [
  { href: '/', label: 'Tổng quan', badge: 'Home' },
  { href: '/quan-ly-san-pham', label: 'Quản lý Sản phẩm'},
  { href: '/dat-hang', label: 'Thực đơn & Đặt hàng'},
  { href: '/hoi-vien', label: 'Hội viên & Đổi Voucher'},
  { href: '/tim-chi-nhanh', label: 'Tìm chi nhánh'},
];

export default function Navbar() {
  const pathname = usePathname();
  const { sqlLogs, clearLogs } = useDb();
  const [showLogs, setShowLogs] = useState(false);

  return (
    <>
      <header className="sticky top-0 z-30 border-b border-amber-200/80 bg-white/95 backdrop-blur">
        <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-3 px-4 py-3 sm:px-6">
          <Link href="/" className="flex items-center gap-2.5">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-amber-800 text-sm font-bold text-amber-50 shadow-sm">
              CF
            </div>
            <div>
              <div className="text-sm font-bold text-stone-900 leading-tight">
                Cafe Nhóm 2 — BTL2
              </div>
              <div className="text-xs text-stone-500">SQL Server 2022</div>
            </div>
          </Link>

          <nav className="flex flex-wrap items-center gap-1.5">
            {NAV_ITEMS.map((item) => {
              const active = pathname === item.href;
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  className={`flex items-center gap-2 rounded-lg px-3 py-1.5 text-sm font-medium transition ${
                    active
                      ? 'bg-amber-800 text-white shadow-sm'
                      : 'text-stone-700 hover:bg-amber-50 hover:text-amber-900'
                  }`}
                >
                  <span>{item.label}</span>
                </Link>
              );
            })}
            <button
              type="button"
              onClick={() => setShowLogs((v) => !v)}
              className={`ml-1 rounded-lg border px-2.5 py-1.5 text-xs font-semibold transition ${
                showLogs
                  ? 'border-amber-700 bg-amber-50 text-amber-900'
                  : 'border-stone-200 text-stone-600 hover:bg-stone-50'
              }`}
            >
              SQL Log ({sqlLogs.length})
            </button>
          </nav>
        </div>
      </header>

      {showLogs && (
        <div className="fixed bottom-4 right-4 z-50 w-[92vw] max-w-lg rounded-2xl border border-stone-200 bg-stone-900 p-4 text-stone-100 shadow-2xl">
          <div className="mb-2 flex items-center justify-between border-b border-stone-700 pb-2">
            <div className="text-xs font-bold uppercase tracking-wider text-amber-400">
              SQL Server Execution Log
            </div>
            <div className="flex items-center gap-2">
              <button
                onClick={clearLogs}
                className="text-xs text-stone-400 hover:text-white"
              >
                Xóa log
              </button>
              <button
                onClick={() => setShowLogs(false)}
                className="rounded bg-stone-800 px-2 py-0.5 text-xs hover:bg-stone-700"
              >
                Đóng
              </button>
            </div>
          </div>
          <div className="max-h-64 space-y-2 overflow-y-auto pr-1 font-mono text-xs">
            {sqlLogs.length === 0 ? (
              <div className="py-4 text-center text-stone-400">
                Chưa có thao tác nào. Hãy thử Thêm/Sửa/Xóa ở các màn hình!
              </div>
            ) : (
              sqlLogs.map((log) => (
                <div key={log.id} className="rounded-lg bg-stone-800/80 p-2.5">
                  <div className="flex items-center justify-between text-[11px]">
                    <span className="font-semibold text-emerald-400">{log.title}</span>
                    <span className="text-stone-400">{log.timestamp}</span>
                  </div>
                  <div className="mt-1 text-[11px] text-stone-300 break-all">{log.detail}</div>
                </div>
              ))
            )}
          </div>
        </div>
      )}
    </>
  );
}
