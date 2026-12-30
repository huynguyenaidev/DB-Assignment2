'use client';

import { useEffect, useRef } from 'react';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import { ExcludedBranch, NearbyBranch } from '../lib/types';

export interface BranchMapProps {
  userLat: number;
  userLng: number;
  radiusKm: number;
  branches: NearbyBranch[];
  excludedBranches: ExcludedBranch[];
  showExcluded: boolean;
  selectedBranchId: string | null;
  selectedProductLabel: string | null;
  onSelectLocation: (lat: number, lng: number) => void;
  onSelectBranch: (maChiNhanh: string) => void;
}

function escapeHtml(raw: string): string {
  return raw
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function formatDistance(meters: number): string {
  if (meters < 1000) return `${Math.round(meters)} m`;
  return `${(meters / 1000).toFixed(2)} km`;
}

function statusLabel(status: NearbyBranch['TrangThai']): string {
  if (status === 'DangMoBan') return 'Đang mở bán';
  if (status === 'TamNgung') return 'Tạm ngưng';
  return 'Đóng cửa';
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

function createUserIcon(): L.DivIcon {
  return L.divIcon({
    className: 'spatial-user-marker',
    html: `<div style="position:relative;display:flex;align-items:center;justify-content:center;width:28px;height:28px;">
      <span style="position:absolute;inset:0;border-radius:9999px;background:rgba(37,99,235,0.25);"></span>
      <span style="position:relative;width:14px;height:14px;border-radius:9999px;background:#2563eb;border:3px solid #ffffff;box-shadow:0 2px 6px rgba(15,23,42,0.35);"></span>
    </div>`,
    iconSize: [28, 28],
    iconAnchor: [14, 14],
    popupAnchor: [0, -14],
  });
}

function createMatchedBranchIcon(rank: number, isSelected: boolean): L.DivIcon {
  const bg = isSelected ? '#92400e' : '#047857';
  const ring = isSelected ? '0 0 0 4px rgba(245,158,11,0.45)' : '0 2px 6px rgba(15,23,42,0.3)';
  const scale = isSelected ? 'transform:scale(1.12);' : '';
  return L.divIcon({
    className: 'spatial-branch-marker',
    html: `<div style="display:flex;align-items:center;justify-content:center;width:30px;height:30px;border-radius:9999px;background:${bg};color:#ffffff;font-size:11px;font-weight:700;border:2px solid #ffffff;box-shadow:${ring};${scale}">#${rank}</div>`,
    iconSize: [30, 30],
    iconAnchor: [15, 15],
    popupAnchor: [0, -16],
  });
}

function createExcludedBranchIcon(): L.DivIcon {
  return L.divIcon({
    className: 'spatial-excluded-marker',
    html: `<div style="display:flex;align-items:center;justify-content:center;width:20px;height:20px;border-radius:9999px;background:#94a3b8;color:#ffffff;font-size:10px;font-weight:700;border:2px solid #ffffff;opacity:0.85;box-shadow:0 1px 4px rgba(15,23,42,0.2);">×</div>`,
    iconSize: [20, 20],
    iconAnchor: [10, 10],
    popupAnchor: [0, -11],
  });
}

function buildMatchedPopupHtml(
  branch: NearbyBranch,
  rank: number,
  selectedProductLabel: string | null
): string {
  const safeName = escapeHtml(branch.TenChiNhanh);
  const safeAddr = escapeHtml(branch.DiaChi);
  const safeHours = escapeHtml(`${branch.GioMoCua} – ${branch.GioDongCua}`);
  const safePhone = branch.SDT ? escapeHtml(branch.SDT) : null;
  const distText = formatDistance(branch.KhoangCachMet);
  const isOpen = branch.TrangThai === 'DangMoBan';

  const productBadge =
    selectedProductLabel && branch.TrangThaiMon === 'ConMon'
      ? `<span style="display:inline-block;padding:2px 7px;border-radius:9999px;background:#d1fae5;color:#065f46;font-size:11px;font-weight:600;">Còn món</span>`
      : '';

  const statusBadge = !isOpen
    ? `<span style="display:inline-block;padding:2px 7px;border-radius:9999px;background:#f1f5f9;color:#475569;font-size:11px;font-weight:600;">${statusLabel(branch.TrangThai)}</span>`
    : '';

  const badgesRow =
    statusBadge || productBadge
      ? `<div style="margin-top:6px;display:flex;flex-wrap:wrap;gap:4px;">${statusBadge}${productBadge}</div>`
      : '';

  const actionHtml = isOpen
    ? `<a href="/dat-hang?chiNhanh=${encodeURIComponent(branch.MaChiNhanh)}" style="display:inline-flex;align-items:center;justify-content:center;width:100%;margin-top:8px;padding:7px 10px;border-radius:8px;background:#92400e;color:#ffffff;font-size:12px;font-weight:600;text-decoration:none;">Đặt hàng →</a>`
    : `<div style="margin-top:8px;padding:6px 8px;border-radius:8px;background:#f1f5f9;color:#64748b;font-size:11px;text-align:center;">Tạm ngưng nhận đơn</div>`;

  return `<div style="min-width:220px;font-family:inherit;line-height:1.4;">
    <div style="display:flex;align-items:flex-start;justify-content:space-between;gap:8px;">
      <div style="font-size:13px;font-weight:700;color:#1c1917;">#${rank} ${safeName}</div>
      <span style="flex-shrink:0;font-size:11px;font-weight:700;color:#047857;background:#ecfdf5;padding:2px 6px;border-radius:6px;">${distText}</span>
    </div>
    <div style="margin-top:4px;font-size:11.5px;color:#57534e;">${safeAddr}</div>
    <div style="margin-top:4px;font-size:11.5px;color:#57534e;">${safeHours}${safePhone ? ` · ${safePhone}` : ''}</div>
    ${badgesRow}
    ${actionHtml}
  </div>`;
}

function buildExcludedPopupHtml(
  branch: ExcludedBranch,
  selectedProductLabel: string | null
): string {
  const safeName = escapeHtml(branch.TenChiNhanh);
  const safeAddr = escapeHtml(branch.DiaChi);
  const distText = formatDistance(branch.KhoangCachMet);
  const reason = escapeHtml(exclusionLabel(branch.LyDoLoai));
  const productNote =
    selectedProductLabel && branch.TrangThaiMon
      ? `<div style="margin-top:3px;font-size:11px;color:#64748b;">Món ${escapeHtml(selectedProductLabel)}: ${branch.TrangThaiMon === 'ConMon' ? 'Còn món' : branch.TrangThaiMon === 'TamHet' ? 'Tạm hết' : 'Không bán'}</div>`
      : '';

  return `<div style="min-width:210px;font-family:inherit;line-height:1.4;">
    <div style="display:flex;align-items:flex-start;justify-content:space-between;gap:8px;">
      <div style="font-size:12.5px;font-weight:700;color:#475569;">${safeName}</div>
      <span style="flex-shrink:0;font-size:11px;font-weight:600;color:#64748b;background:#f1f5f9;padding:2px 6px;border-radius:6px;">${distText}</span>
    </div>
    <div style="margin-top:4px;font-size:11px;color:#64748b;">${safeAddr}</div>
    <div style="margin-top:6px;padding:3px 7px;border-radius:6px;background:#fef2f2;color:#991b1b;font-size:11px;font-weight:600;">${reason}</div>
    ${productNote}
  </div>`;
}

export default function BranchMap({
  userLat,
  userLng,
  radiusKm,
  branches,
  excludedBranches,
  showExcluded,
  selectedBranchId,
  selectedProductLabel,
  onSelectLocation,
  onSelectBranch,
}: BranchMapProps) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<L.Map | null>(null);
  const userMarkerRef = useRef<L.Marker | null>(null);
  const radiusCircleRef = useRef<L.Circle | null>(null);
  const markersLayerRef = useRef<L.LayerGroup | null>(null);
  const branchMarkersRef = useRef<Map<string, L.Marker>>(new Map());
  const onSelectLocationRef = useRef(onSelectLocation);
  const onSelectBranchRef = useRef(onSelectBranch);

  useEffect(() => {
    onSelectLocationRef.current = onSelectLocation;
  }, [onSelectLocation]);

  useEffect(() => {
    onSelectBranchRef.current = onSelectBranch;
  }, [onSelectBranch]);

  // Khởi tạo bản đồ Leaflet 1 lần duy nhất và hủy sạch khi unmount (React 19 StrictMode)
  useEffect(() => {
    const el = containerRef.current;
    if (!el || mapRef.current) return;

    const map = L.map(el, {
      center: [userLat, userLng],
      zoom: 13,
      zoomControl: true,
    });

    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
    }).addTo(map);

    const radiusCircle = L.circle([userLat, userLng], {
      radius: radiusKm * 1000,
      color: '#b45309',
      weight: 2,
      dashArray: '6 6',
      fillColor: '#f59e0b',
      fillOpacity: 0.12,
    }).addTo(map);

    const userMarker = L.marker([userLat, userLng], {
      icon: createUserIcon(),
      draggable: true,
      zIndexOffset: 1000,
    })
      .addTo(map)
      .bindPopup(
        `<div style="font-size:12px;line-height:1.4;"><strong>Vị trí của bạn</strong><br/>Kéo thả ghim hoặc click bản đồ để đổi.</div>`
      );

    userMarker.on('dragend', () => {
      const pos = userMarker.getLatLng();
      onSelectLocationRef.current(
        Math.round(pos.lat * 1_000_000) / 1_000_000,
        Math.round(pos.lng * 1_000_000) / 1_000_000
      );
    });

    map.on('click', (e: L.LeafletMouseEvent) => {
      onSelectLocationRef.current(
        Math.round(e.latlng.lat * 1_000_000) / 1_000_000,
        Math.round(e.latlng.lng * 1_000_000) / 1_000_000
      );
    });

    const markersLayer = L.layerGroup().addTo(map);

    mapRef.current = map;
    userMarkerRef.current = userMarker;
    radiusCircleRef.current = radiusCircle;
    markersLayerRef.current = markersLayer;

    const currentMarkersMap = branchMarkersRef.current;

    return () => {
      currentMarkersMap.clear();
      map.remove();
      mapRef.current = null;
      userMarkerRef.current = null;
      radiusCircleRef.current = null;
      markersLayerRef.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Cập nhật vị trí người dùng, vòng tròn bán kính & fitBounds
  useEffect(() => {
    const map = mapRef.current;
    const userMarker = userMarkerRef.current;
    const radiusCircle = radiusCircleRef.current;
    if (!map || !userMarker || !radiusCircle) return;

    userMarker.setLatLng([userLat, userLng]);
    radiusCircle.setLatLng([userLat, userLng]);
    radiusCircle.setRadius(radiusKm * 1000);

    const bounds = radiusCircle.getBounds();
    if (bounds.isValid()) {
      map.fitBounds(bounds, { padding: [28, 28], maxZoom: 15 });
    }
  }, [userLat, userLng, radiusKm]);

  // Vẽ lại các marker chi nhánh phù hợp và bị loại
  useEffect(() => {
    const layer = markersLayerRef.current;
    if (!layer) return;

    layer.clearLayers();
    branchMarkersRef.current.clear();

    if (showExcluded) {
      for (const cn of excludedBranches) {
        const marker = L.marker([cn.ViDo, cn.KinhDo], {
          icon: createExcludedBranchIcon(),
          zIndexOffset: -100,
        }).bindPopup(buildExcludedPopupHtml(cn, selectedProductLabel));
        marker.addTo(layer);
        branchMarkersRef.current.set(cn.MaChiNhanh, marker);
      }
    }

    branches.forEach((cn, idx) => {
      const rank = idx + 1;
      const isSelected = cn.MaChiNhanh === selectedBranchId;
      const marker = L.marker([cn.ViDo, cn.KinhDo], {
        icon: createMatchedBranchIcon(rank, isSelected),
        zIndexOffset: isSelected ? 500 : 100 - idx,
      }).bindPopup(buildMatchedPopupHtml(cn, rank, selectedProductLabel));

      marker.on('click', () => {
        onSelectBranchRef.current(cn.MaChiNhanh);
      });

      marker.addTo(layer);
      branchMarkersRef.current.set(cn.MaChiNhanh, marker);
    });
  }, [branches, excludedBranches, showExcluded, selectedBranchId, selectedProductLabel]);

  // Đồng bộ từ danh sách bên trái sang bản đồ: flyTo & mở popup
  useEffect(() => {
    const map = mapRef.current;
    if (!map || !selectedBranchId) return;

    const marker = branchMarkersRef.current.get(selectedBranchId);
    if (!marker) return;

    const pos = marker.getLatLng();
    map.flyTo(pos, Math.max(map.getZoom(), 14), { duration: 0.45 });
    marker.openPopup();
  }, [selectedBranchId, branches]);

  return (
    <div className="relative isolate z-0 h-full w-full">
      <div ref={containerRef} className="h-full w-full" />
    </div>
  );
}
