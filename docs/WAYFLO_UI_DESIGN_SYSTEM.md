# WAYFLO — UI DESIGN SYSTEM & IMPLEMENTATION RULES

Tài liệu hợp nhất v1.0 · 15/10/2026 · Sky Glass · Visitor + Building Staff.

Đây là bản tự chứa quy chuẩn, 221 token, bản xuất Flutter và CSS. JSON ở phụ lục A là nguồn giá trị chuẩn; Dart/CSS phải được sinh đồng bộ. Không sửa ba bảng giá trị độc lập.

Các bản xuất trong tài liệu là snapshot v1.0. Khi thay token phải tăng phiên bản và cập nhật cả tài liệu lẫn exports. Không sửa logic xác thực, API hoặc quyền khi làm theme.

# WayFlo Sky Glass — UI Standard v1.0

Ngày chốt: 15/10/2026. Áp dụng định hướng cho Visitor và Building Staff.

## Nguồn chuẩn duy nhất

`wayflo-sky-glass.tokens.json` là nguồn chuẩn của màu, khoảng cách, kích thước, typography, motion và component. Các giá trị được chủ động chuẩn hóa từ theme CSS đã cung cấp, bộ 58 mockup đã duyệt và cấu trúc Flutter hiện tại; không phải giá trị trích xuất chính xác từ ảnh AI.

Hai bản xuất được tạo tự động từ JSON:

- `wayflo_design_tokens.dart`: dùng khi tích hợp Flutter.
- `wayflo-theme-tokens.css`: dùng cho canvas/web viewer.

Lệnh tạo lại: `node generate-tokens.cjs`. Lệnh kiểm tra đồng bộ: `node generate-tokens.cjs --check`.

Chỉ sửa JSON rồi tạo lại bản xuất. Không duy trì bảng màu Flutter và CSS bằng hai bộ số riêng. File CSS mới ở đây là bản mobile Sky Glass v1; file trong Downloads là tài liệu tham khảo cũ dành cả web/landing.

Trạng thái: đã chốt tài liệu và bản xuất để làm nền tảng; chưa tích hợp vào source ứng dụng, chưa đổi giao diện các màn. File Dart đã sinh nhưng cần chạy formatter/analyzer trong SDK Flutter của dự án khi tích hợp.

## 1. Nhận diện

### Khung thiết kế mobile đã chốt

- Thiết kế và duyệt chính ở **390 × 844 logical px**; 393 px là độ rộng đối chiếu gần nhất. Đây là quy ước của WayFlo, không phải kích thước bắt buộc cho mọi thiết bị iOS/Android.
- Flutter dùng logical pixels, không phải độ phân giải pixel vật lý. Không khóa giao diện production vào width 390 và không thu nhỏ cả trang bằng scale/FittedBox để giả vờ vừa màn.
- Lề ngang mặc định 20 px: vùng nội dung ở khung 390 là 350 px. Khoảng cách thường 8–12 px giữa thành phần liên quan, 16–24 px giữa nhóm; tránh cộng dồn padding dư.
- Form ngắn như đăng nhập phải thấy đủ các hành động chính trong một màn ở cỡ chữ mặc định, bàn phím đóng. Thu gọn hình trang trí trước; giữ vùng bấm tối thiểu 48 px.
- Vẫn kiểm tra 320–360 px, 393 px, 412 px, màn thấp, safe area, bàn phím và chữ lớn. Form dài, thông báo lỗi hoặc chế độ trợ năng được phép cuộn; không cắt nội dung hay tắt text scaling.
- Khung web để duyệt mặc định 390 × 844. Web dùng cùng widget mobile, không phải bản thiết kế desktop riêng.

Sky Glass = trắng lạnh, xanh royal blue, chữ navy, viền nhẹ. Glass chỉ dùng tại overlay nhỏ trên bản đồ. Form, danh sách, card thông tin và bottom sheet dùng nền đặc để giữ độ rõ.

Không chuyển sang bảng mint trong giai đoạn này. Không tự thêm màu thương hiệu riêng cho Staff, AI, auth hay thiết lập trải nghiệm.

## 2. Màu chuẩn

| Vai trò | Mã | Token JSON |
|---|---|---|
| Nút/hành động chính | `#2563EB` | `color.action.primary` |
| Nhấn giữ | `#1E40AF` | `color.action.pressed` |
| Brand trang trí | `#3B82F6` | `color.brand.accent` |
| Nền trang | `#F6FAFF` | `color.background.page` |
| Card/form/sheet | `#FFFFFF` | `color.background.surface` |
| Nền 3D | `#EDF5FE` | `color.background.viewer` |
| Heading | `#101B3B` | `color.text.heading` |
| Nội dung chính | `#243454` | `color.text.primary` |
| Nội dung phụ | `#526481` | `color.text.secondary` |
| Chú thích/placeholder | `#62728C` | `color.text.muted` / `placeholder` |
| Viền card | `#D6E4F5` | `color.border.default` |
| Viền input | `#7C91B0` | `color.border.control` |
| Đã hoàn thành/đang mở | `#15803D` | `color.status.success` |
| Sắp bắt đầu/cần chú ý | `#92400E` | `color.status.warning` |
| Lỗi/thao tác chặn/xóa | `#B91C1C` | `color.status.danger` |

Mỗi trạng thái có foreground, background và border riêng. Ví dụ badge Sắp bắt đầu dùng chữ warning trên warningBackground; không dùng chữ cam nhạt trên nền trắng. Chữ trắng trên primary đạt khoảng 5.17:1; không thay primary bằng blue500 cho nút có chữ trắng nhỏ.

`color.border.subtle` chỉ dùng trang trí; không dùng làm dấu hiệu duy nhất của input, focus hoặc lựa chọn. Khi trạng thái quan trọng, luôn kèm icon/nhãn, không chỉ đổi màu.

## 3. Typography

| Style | Cỡ / line-height / weight | Dùng ở đâu |
|---|---|---|
| display | 32 / 1.20 / 800 | Onboarding hoặc thông điệp lớn |
| pageTitle | 26 / 1.25 / 700 | Tiêu đề trang gốc như Tổng quan, Đã lưu |
| appBar | 18 / 1.35 / 700 | Header trang con có nút Back |
| sectionTitle | 20 / 1.30 / 700 | Ca trực hôm nay, Khám phá tòa nhà |
| cardTitle | 16 / 1.40 / 600 | Tên POI, ca trực, tòa nhà |
| body | 16 / 1.50 / 400 | Nội dung chính, input |
| bodySmall | 14 / 1.50 / 400 | Mô tả, địa chỉ |
| label | 14 / 1.40 / 600 | Nhãn form, chip |
| caption | 12 / 1.45 / 500 | Metadata, badge |
| navigation | 11 / 1.30 / 600 | Nhãn tab dưới màn hình |
| button | 14 / 1.40 / 600 | Nút |

Font mục tiêu là Inter có đủ dấu tiếng Việt. Pubspec hiện chưa khai báo font này; bản Dart để text style kế thừa font từ ThemeData, không giả định đã có Inter. Khi tích hợp, hoặc bundle Inter và cấu hình một lần tại AppTheme, hoặc dùng font hệ thống thống nhất cho toàn bộ app trong giai đoạn đầu. Không tải font mạng lúc chạy chỉ để mở màn hình.

Không dùng fontWeight 900 mặc định cho mọi tiêu đề. Không tắt text scaling. Không đặt chiều cao cố định khiến label/description lỗi khi chữ lớn. Giá trị trong token là kích thước logic, không phải pixel của ảnh mockup 853 × 1844.

## 4. Spacing và hình học

- Scale chính: 4, 8, 12, 16, 20, 24, 28, 32, 40, 48, 64. 2 chỉ là điều chỉnh quang học.
- Lề ngang trang: 20; màn nhỏ có thể dùng compactGutter 16 theo quy tắc chung, không tự đặt mỗi trang một số.
- Khoảng cách giữa section: 24; trong card: 12; giữa icon và chữ: 8.
- Chip bo 12; nút/input/control bo 14; card bo 20; dialog bo 24; bottom sheet bo 28.
- Pill chỉ cho badge/filter phù hợp; không biến mọi card/nút thành pill.
- Nội dung card padding 16; sheet padding 20.
- Vùng chạm tối thiểu 48 × 48. Chip có thể nhìn cao 36 nhưng hit area vẫn 48.

## 5. Component contract

| Component | Quy chuẩn |
|---|---|
| Primary button | min-height 48, radius 14, padding ngang 20; primary/inverse; không ép chiều cao khi chữ xuống dòng |
| Secondary button | cùng kích thước, nền trắng, chữ primary, viền rõ |
| Input | min-height 52, radius 14, nền trắng, border.control; focus 2; label luôn nhìn thấy; error ngay dưới trường |
| Search | min-height 52, radius 14, icon xanh; giữ search/microphone/QR đúng trạng thái tính năng hiện có |
| Card | radius 20, nền trắng, viền default, shadow.card nhẹ; tránh shadow dày cho từng hàng danh sách |
| Chip | visual height 36, hit 48, active xanh/chữ trắng; selected có nhãn/semantics rõ |
| Bottom sheet | radius trên 28, nền trắng đặc, handle 36 × 4; scroll được; tính safe area |
| Bottom navigation | nền trắng, min-height 72 cộng safe area; 5 tab; icon 23; selected xanh trên nền xanh nhạt |
| Map control | 48 × 48, radius 14, icon 24; glass có nền trắng đặc dự phòng khi hiệu năng/contrast không phù hợp |
| Floor selector | item min-height 48; active xanh/chữ trắng; ALL và nhãn tầng lấy từ dữ liệu thật |
| Badge | min-height 24, caption 12; color.status.* theo nghĩa nghiệp vụ |

App bar min-height 64 cộng safe area; cho phép tăng chiều cao nếu nội dung/chữ lớn cần thêm chỗ. Không cộng safe area hai lần. Bottom navigation 72 là baseline, không ép cứng trong mọi chế độ text scale.

Visitor và Staff dùng cùng component system. Tab và hành động vẫn theo vai trò hiện có. Không đổi chức năng/API bằng việc áp dụng theme.

## 6. Map và 3D

- Dùng `color.map.*` cho map ngoài trời; không đưa màu hard-code vào file palette.
- Dùng `color.scene.*` cho Three.js/3D. WfColors.sceneWall, sceneFloor, sceneRoom... được xuất cùng nguồn với CSS `--wf-color-scene-wall`, v.v.
- Route xanh dương với halo trắng; origin xanh lá; destination cam đậm; chuyển tầng/connector tím.
- Thang máy tím, thang bộ amber, thang cuốn xanh đậm cyan; luôn có icon hoặc nhãn.
- Scene material color không đủ để quyết định màu ảnh cuối: lighting, tone mapping, transparency và color space cần QA thật khi triển khai.
- Tầng không hoạt động opacity 0.30, khi xem route 0.18 là baseline và có thể cần điều chỉnh cho scene; không áp opacity này lên text/controls.
- Cây, thang cuốn, ánh sáng và chi tiết kiến trúc trong mockup là định hướng render/asset riêng, không phải thứ theme token tự tạo ra.
- Route width 4 và halo 8 là baseline logical screen width; phải chuyển đúng đơn vị của renderer, không dùng trực tiếp làm mét trong Three.js.
- Blur 16 chỉ trên vài control nhỏ, không blur toàn màn hay toàn canvas. Giữ bản fallback opaque.

## 7. Motion và trạng thái

- Fast 120 ms; normal 180 ms; slow 320 ms; camera 700 ms.
- Standard ease cubic (0.2, 0, 0, 1); ease-out (0.16, 1, 0.3, 1).
- Khi giảm chuyển động: Flutter kiểm tra MediaQuery.disableAnimations, CSS đã có prefers-reduced-motion; không ép camera xoay tự động.
- Loading: indicator primary, giữ không gian bố cục; error có mô tả và Thử lại; empty state có hướng dẫn tiếp theo.
- Disabled: nền slate200, chữ slate500; không chỉ giảm opacity toàn component.
- Demo/preview phải có nhãn; theme không biến dữ liệu mẫu thành chức năng đã kết nối.
- Nút gửi mutation khóa khi đang gửi; giữ error message và nội dung nhập theo logic hiện có.

## 8. Mapping vào Flutter hiện tại

Khi bắt đầu triển khai, thêm file Dart vào `lib/app/theme/wayflo_design_tokens.dart`, giữ các class AppColors/AppUi/AppTextStyles làm lớp alias để các màn cũ còn tương thích.

| API hiện tại | Token thay thế |
|---|---|
| AppColors.primary | WfColors.actionPrimary |
| AppColors.primaryStrong | WfColors.actionPressed (kiểm tra nghĩa ở từng call site) |
| AppColors.primaryDisabled | WfColors.actionDisabled |
| AppColors.background | WfColors.backgroundPage |
| AppColors.surface | WfColors.backgroundSurface |
| AppColors.surfaceSoft | WfColors.backgroundSubtle |
| AppColors.selected | WfColors.backgroundSelected |
| AppColors.textPrimary | WfColors.textPrimary; heading dùng textHeading |
| AppColors.textSecondary/textMuted/hint | WfColors.textSecondary/textMuted/textPlaceholder |
| AppColors.border/divider | WfColors.borderDefault/borderSubtle |
| AppColors.success/warning/error | WfColors.statusSuccess/statusWarning/statusDanger |
| AppUi.pageInset | WfSize.pageGutter |
| AppUi.controlRadius/cardRadius/sheetRadius | WfRadius.control/card/sheet |
| AppTextStyles.pageTitle/sectionTitle/body/caption | WfType.pageTitle/sectionTitle/body/caption |
| NavColors / setup_* | alias về token semantic, không giữ bản sao palette |
| HomeMapPaint và Owner viewer | đọc các token map/scene cùng nguồn |

`AppColors.google` là màu riêng của bên thứ ba; không đổi theo brand WayFlo.

Phải migrate foreground của disabled button cùng background; code hiện dùng trắng/white70 nên đổi một mình primaryDisabled sẽ không đủ. AppPrimaryButton hiện dùng ElevatedButton, vì vậy khi tích hợp cần cấu hình cả ElevatedButtonTheme lẫn FilledButtonTheme hoặc thống nhất widget, không chỉ sửa một theme mà cho rằng mọi nút đã đổi.

## 9. Lộ trình áp dụng

1. Chốt JSON này là baseline v1.0 và thêm exports vào repo trong task triển khai.
2. Tích hợp AppTheme, ColorScheme, typography và component themes bằng token explicit; tránh seed tự sinh màu chệch khỏi baseline.
3. Cập nhật shared widgets và alias trước. Chụp baseline và kiểm tra cả Visitor/Staff vì shared theme ảnh hưởng toàn app.
4. Làm từng màn theo số mockup: bắt đầu 15 Bản đồ, 16 Tìm kiếm, 18 Chi tiết tòa nhà, 21 Bản đồ 3D.
5. Tiếp tục các nhóm auth/personalization/profile/Staff theo plan được chọn.
6. Mỗi màn bỏ hard-code thuộc theme và dùng token; giữ các trường hợp màu dữ liệu, icon bên thứ ba, màu map provider cần thiết.

Đổi theme chung có thể làm các màn chưa migrate thay đổi theo. Cần kiểm tra rộng shared widgets, không hứa chỉ một màn bị ảnh hưởng khi sửa AppColors toàn cục.

## 10. Tiêu chí UI được coi là chuẩn hóa

- Màu/kích thước có sẵn đều tham chiếu token; nếu cần giá trị mới, bổ sung JSON và nêu lý do.
- Flutter và viewer CSS được generate cùng một version; `--check` không báo lệch.
- Text + nền đặc cho các cặp chính đạt contrast 4.5:1; cặp icon/control cần kiểm tra 3:1 khi render. Glass/map phải kiểm tra trên nền thực, không suy ra từ ảnh mẫu.
- Text scaling 1.0, 1.3 và 2.0 được kiểm tra cho form và hành động chính; không cắt mất nội dung thiết yếu.
- Màn hẹp 320 logical px, màn thường 390, màn rộng, bàn phím và safe area dùng được.
- Kiểm tra loading/error/empty/disabled/selected/pressed theo chức năng của màn.
- Flutter analyze/test phù hợp khi tích hợp; visual QA trên thiết bị thật cho map, WebView và gesture.
- Thay đổi palette/geometry đã duyệt tăng version; cập nhật brief và ảnh cần sửa, không âm thầm đổi số mỗi màn.

## Ví dụ sử dụng sau khi tích hợp

```dart
Container(
  padding: const EdgeInsets.all(WfSpace.s16),
  decoration: BoxDecoration(
    color: WfColors.backgroundSurface,
    borderRadius: BorderRadius.circular(WfRadius.card),
    border: Border.all(color: WfColors.borderDefault),
    boxShadow: WfShadows.card,
  ),
  child: Text('WayFlo Demo Mall', style: WfType.cardTitle),
)
```

```css
.viewer-control {
  min-width: var(--wf-component-map-control-size);
  min-height: var(--wf-component-map-control-size);
  border-radius: var(--wf-component-map-control-radius);
  color: var(--wf-component-map-control-foreground);
  background: var(--wf-color-background-surface);
}
```

Thứ tự nguồn chuẩn: token JSON v1.0 -> component contract -> mockup định hướng -> implementation. Khi ảnh có sai dấu/chữ, màu nhỏ lệch nhau hoặc bố cục minh họa không đủ trạng thái, ưu tiên source nghiệp vụ và tài liệu chuẩn này.



# PHỤ LỤC A — TOKEN JSON ĐẦY ĐỦ

```json
{
  "name": "WayFlo Sky Glass",
  "version": "1.0.0",
  "status": "Design baseline — approved visual direction, not yet applied to app",
  "updated": "2026-10-15",
  "units": {
    "dimension": "logical pixels: Flutter dp / CSS px at default text scale",
    "duration": "milliseconds",
    "color": "sRGB #RRGGBB or #RRGGBBAA; alpha is last",
    "textHeight": "unitless font-size multiplier",
    "fontWeight": "numeric 100–900"
  },
  "sources": [
    "Approved 58 standalone mockups in ../wayflo-sky-glass/",
    "C:/Users/huybe/Downloads/wayflo-theme-tokens.css",
    "C:/Users/huybe/Desktop/BE&AI/wayflo-mobile/lib/app/theme/"
  ],
  "tokens": {
    "color": {
      "primitive": {
        "white": {
          "type": "color",
          "value": "#FFFFFF"
        },
        "blue50": {
          "type": "color",
          "value": "#EFF6FF"
        },
        "blue100": {
          "type": "color",
          "value": "#DBEAFE"
        },
        "blue200": {
          "type": "color",
          "value": "#BFDBFE"
        },
        "blue300": {
          "type": "color",
          "value": "#93C5FD"
        },
        "blue400": {
          "type": "color",
          "value": "#60A5FA"
        },
        "blue500": {
          "type": "color",
          "value": "#3B82F6"
        },
        "blue600": {
          "type": "color",
          "value": "#2563EB"
        },
        "blue700": {
          "type": "color",
          "value": "#1D4ED8"
        },
        "blue800": {
          "type": "color",
          "value": "#1E40AF"
        },
        "blue900": {
          "type": "color",
          "value": "#1E3A8A"
        },
        "slate50": {
          "type": "color",
          "value": "#F8FAFC"
        },
        "slate100": {
          "type": "color",
          "value": "#F1F5F9"
        },
        "slate200": {
          "type": "color",
          "value": "#E2E8F0"
        },
        "slate300": {
          "type": "color",
          "value": "#CBD5E1"
        },
        "slate500": {
          "type": "color",
          "value": "#64748B"
        },
        "slate600": {
          "type": "color",
          "value": "#475569"
        },
        "slate700": {
          "type": "color",
          "value": "#334155"
        },
        "slate900": {
          "type": "color",
          "value": "#0F172A"
        }
      },
      "background": {
        "page": {
          "type": "color",
          "value": "#F6FAFF"
        },
        "surface": {
          "type": "color",
          "value": "{color.primitive.white}"
        },
        "subtle": {
          "type": "color",
          "value": "{color.primitive.blue50}"
        },
        "viewer": {
          "type": "color",
          "value": "#EDF5FE"
        },
        "selected": {
          "type": "color",
          "value": "{color.primitive.blue100}"
        },
        "disabled": {
          "type": "color",
          "value": "{color.primitive.slate200}"
        }
      },
      "text": {
        "heading": {
          "type": "color",
          "value": "#101B3B"
        },
        "primary": {
          "type": "color",
          "value": "#243454"
        },
        "secondary": {
          "type": "color",
          "value": "#526481"
        },
        "muted": {
          "type": "color",
          "value": "#62728C"
        },
        "inverse": {
          "type": "color",
          "value": "{color.primitive.white}"
        },
        "link": {
          "type": "color",
          "value": "{color.primitive.blue700}"
        },
        "disabled": {
          "type": "color",
          "value": "{color.primitive.slate500}"
        },
        "placeholder": {
          "type": "color",
          "value": "#62728C"
        }
      },
      "brand": {
        "accent": {
          "type": "color",
          "value": "{color.primitive.blue500}"
        }
      },
      "action": {
        "primary": {
          "type": "color",
          "value": "{color.primitive.blue600}"
        },
        "hover": {
          "type": "color",
          "value": "{color.primitive.blue700}"
        },
        "pressed": {
          "type": "color",
          "value": "{color.primitive.blue800}"
        },
        "foreground": {
          "type": "color",
          "value": "{color.text.inverse}"
        },
        "disabled": {
          "type": "color",
          "value": "{color.background.disabled}"
        },
        "disabledForeground": {
          "type": "color",
          "value": "{color.text.disabled}"
        }
      },
      "border": {
        "subtle": {
          "type": "color",
          "value": "#E7EFF9"
        },
        "default": {
          "type": "color",
          "value": "#D6E4F5"
        },
        "control": {
          "type": "color",
          "value": "#7C91B0"
        },
        "focus": {
          "type": "color",
          "value": "{color.action.primary}"
        }
      },
      "status": {
        "success": {
          "type": "color",
          "value": "#15803D"
        },
        "successBackground": {
          "type": "color",
          "value": "#F0FDF4"
        },
        "successBorder": {
          "type": "color",
          "value": "#BBF7D0"
        },
        "warning": {
          "type": "color",
          "value": "#92400E"
        },
        "warningBackground": {
          "type": "color",
          "value": "#FFFBEB"
        },
        "warningBorder": {
          "type": "color",
          "value": "#FDE68A"
        },
        "danger": {
          "type": "color",
          "value": "#B91C1C"
        },
        "dangerBackground": {
          "type": "color",
          "value": "#FEF2F2"
        },
        "dangerBorder": {
          "type": "color",
          "value": "#FECACA"
        },
        "info": {
          "type": "color",
          "value": "#1D4ED8"
        },
        "infoBackground": {
          "type": "color",
          "value": "#EFF6FF"
        },
        "infoBorder": {
          "type": "color",
          "value": "#BFDBFE"
        }
      },
      "overlay": {
        "scrim": {
          "type": "color",
          "value": "#101B3B66"
        },
        "glass": {
          "type": "color",
          "value": "#FFFFFFE0"
        },
        "glassBorder": {
          "type": "color",
          "value": "#FFFFFFEB"
        }
      },
      "map": {
        "background": {
          "type": "color",
          "value": "#F6F9FE"
        },
        "water": {
          "type": "color",
          "value": "#CFE5FC"
        },
        "park": {
          "type": "color",
          "value": "#EAF5F0"
        },
        "land": {
          "type": "color",
          "value": "#F0F4FA"
        },
        "building": {
          "type": "color",
          "value": "#E2EAF5"
        },
        "pin": {
          "type": "color",
          "value": "{color.action.primary}"
        },
        "user": {
          "type": "color",
          "value": "{color.primitive.blue500}"
        },
        "route": {
          "type": "color",
          "value": "{color.action.primary}"
        },
        "routeHalo": {
          "type": "color",
          "value": "{color.primitive.white}"
        },
        "origin": {
          "type": "color",
          "value": "#15803D"
        },
        "destination": {
          "type": "color",
          "value": "#C2410C"
        },
        "blocked": {
          "type": "color",
          "value": "{color.status.danger}"
        }
      },
      "scene": {
        "background": {
          "type": "color",
          "value": "{color.background.viewer}"
        },
        "floor": {
          "type": "color",
          "value": "#E4EFF8"
        },
        "wall": {
          "type": "color",
          "value": "#CAD6E2"
        },
        "wallEdge": {
          "type": "color",
          "value": "#64748B"
        },
        "room": {
          "type": "color",
          "value": "#D6EAFE"
        },
        "roomSelected": {
          "type": "color",
          "value": "#60A5FA"
        },
        "route": {
          "type": "color",
          "value": "{color.map.route}"
        },
        "routeHalo": {
          "type": "color",
          "value": "{color.map.routeHalo}"
        },
        "connector": {
          "type": "color",
          "value": "#7C3AED"
        },
        "elevator": {
          "type": "color",
          "value": "#7C3AED"
        },
        "stair": {
          "type": "color",
          "value": "#92400E"
        },
        "escalator": {
          "type": "color",
          "value": "#0369A1"
        },
        "restroom": {
          "type": "color",
          "value": "#475569"
        },
        "blocked": {
          "type": "color",
          "value": "{color.status.danger}"
        }
      }
    },
    "spacing": {
      "s0": {
        "type": "dimension",
        "value": 0
      },
      "s2": {
        "type": "dimension",
        "value": 2
      },
      "s4": {
        "type": "dimension",
        "value": 4
      },
      "s8": {
        "type": "dimension",
        "value": 8
      },
      "s12": {
        "type": "dimension",
        "value": 12
      },
      "s16": {
        "type": "dimension",
        "value": 16
      },
      "s20": {
        "type": "dimension",
        "value": 20
      },
      "s24": {
        "type": "dimension",
        "value": 24
      },
      "s28": {
        "type": "dimension",
        "value": 28
      },
      "s32": {
        "type": "dimension",
        "value": 32
      },
      "s40": {
        "type": "dimension",
        "value": 40
      },
      "s48": {
        "type": "dimension",
        "value": 48
      },
      "s64": {
        "type": "dimension",
        "value": 64
      }
    },
    "radius": {
      "small": {
        "type": "dimension",
        "value": 8
      },
      "chip": {
        "type": "dimension",
        "value": 12
      },
      "control": {
        "type": "dimension",
        "value": 14
      },
      "card": {
        "type": "dimension",
        "value": 20
      },
      "dialog": {
        "type": "dimension",
        "value": 24
      },
      "sheet": {
        "type": "dimension",
        "value": 28
      },
      "pill": {
        "type": "dimension",
        "value": 9999
      }
    },
    "size": {
      "pageGutter": {
        "type": "dimension",
        "value": "{spacing.s20}"
      },
      "compactGutter": {
        "type": "dimension",
        "value": "{spacing.s16}"
      },
      "touchTarget": {
        "type": "dimension",
        "value": 48
      },
      "button": {
        "type": "dimension",
        "value": 48
      },
      "input": {
        "type": "dimension",
        "value": 52
      },
      "search": {
        "type": "dimension",
        "value": 52
      },
      "iconSmall": {
        "type": "dimension",
        "value": 16
      },
      "iconMedium": {
        "type": "dimension",
        "value": 20
      },
      "iconLarge": {
        "type": "dimension",
        "value": 24
      },
      "iconHero": {
        "type": "dimension",
        "value": 32
      },
      "mapPin": {
        "type": "dimension",
        "value": 40
      },
      "mapControl": {
        "type": "dimension",
        "value": 48
      },
      "avatar": {
        "type": "dimension",
        "value": 64
      },
      "appBar": {
        "type": "dimension",
        "value": 64
      },
      "bottomNavigation": {
        "type": "dimension",
        "value": 72
      },
      "dragHandleWidth": {
        "type": "dimension",
        "value": 36
      },
      "dragHandleHeight": {
        "type": "dimension",
        "value": 4
      },
      "border": {
        "type": "dimension",
        "value": 1
      },
      "focusBorder": {
        "type": "dimension",
        "value": 2
      },
      "focusRing": {
        "type": "dimension",
        "value": 3
      },
      "focusOffset": {
        "type": "dimension",
        "value": 3
      },
      "glassBlur": {
        "type": "dimension",
        "value": 16
      },
      "routeWidth": {
        "type": "dimension",
        "value": 4
      },
      "routeHaloWidth": {
        "type": "dimension",
        "value": 8
      }
    },
    "typography": {
      "display": {
        "type": "textStyle",
        "value": {
          "fontSize": 32,
          "height": 1.2,
          "weight": 800,
          "letterSpacing": -0.7,
          "color": "{color.text.heading}"
        }
      },
      "pageTitle": {
        "type": "textStyle",
        "value": {
          "fontSize": 26,
          "height": 1.25,
          "weight": 700,
          "letterSpacing": -0.4,
          "color": "{color.text.heading}"
        }
      },
      "appBar": {
        "type": "textStyle",
        "value": {
          "fontSize": 18,
          "height": 1.35,
          "weight": 700,
          "letterSpacing": -0.2,
          "color": "{color.text.heading}"
        }
      },
      "sectionTitle": {
        "type": "textStyle",
        "value": {
          "fontSize": 20,
          "height": 1.3,
          "weight": 700,
          "letterSpacing": -0.3,
          "color": "{color.text.heading}"
        }
      },
      "cardTitle": {
        "type": "textStyle",
        "value": {
          "fontSize": 16,
          "height": 1.4,
          "weight": 600,
          "letterSpacing": 0,
          "color": "{color.text.heading}"
        }
      },
      "body": {
        "type": "textStyle",
        "value": {
          "fontSize": 16,
          "height": 1.5,
          "weight": 400,
          "letterSpacing": 0,
          "color": "{color.text.primary}"
        }
      },
      "bodySmall": {
        "type": "textStyle",
        "value": {
          "fontSize": 14,
          "height": 1.5,
          "weight": 400,
          "letterSpacing": 0,
          "color": "{color.text.secondary}"
        }
      },
      "label": {
        "type": "textStyle",
        "value": {
          "fontSize": 14,
          "height": 1.4,
          "weight": 600,
          "letterSpacing": 0,
          "color": "{color.text.primary}"
        }
      },
      "caption": {
        "type": "textStyle",
        "value": {
          "fontSize": 12,
          "height": 1.45,
          "weight": 500,
          "letterSpacing": 0,
          "color": "{color.text.secondary}"
        }
      },
      "navigation": {
        "type": "textStyle",
        "value": {
          "fontSize": 11,
          "height": 1.3,
          "weight": 600,
          "letterSpacing": 0,
          "color": "{color.text.secondary}"
        }
      },
      "button": {
        "type": "textStyle",
        "value": {
          "fontSize": 14,
          "height": 1.4,
          "weight": 600,
          "letterSpacing": 0,
          "color": "{color.text.inverse}"
        }
      }
    },
    "motion": {
      "fast": {
        "type": "duration",
        "value": 120
      },
      "normal": {
        "type": "duration",
        "value": 180
      },
      "slow": {
        "type": "duration",
        "value": 320
      },
      "camera": {
        "type": "duration",
        "value": 700
      },
      "ease": {
        "type": "cubicBezier",
        "value": [
          0.2,
          0,
          0,
          1
        ]
      },
      "easeOut": {
        "type": "cubicBezier",
        "value": [
          0.16,
          1,
          0.3,
          1
        ]
      }
    },
    "shadow": {
      "card": {
        "type": "shadow",
        "value": {
          "color": "#101B3B0A",
          "blur": 12,
          "spread": 0,
          "x": 0,
          "y": 4
        }
      },
      "floating": {
        "type": "shadow",
        "value": {
          "color": "#1F47801F",
          "blur": 24,
          "spread": 0,
          "x": 0,
          "y": 8
        }
      },
      "sheet": {
        "type": "shadow",
        "value": {
          "color": "#101B3B14",
          "blur": 32,
          "spread": 0,
          "x": 0,
          "y": -8
        }
      },
      "primary": {
        "type": "shadow",
        "value": {
          "color": "#2563EB2E",
          "blur": 20,
          "spread": 0,
          "x": 0,
          "y": 8
        }
      }
    },
    "opacity": {
      "inactiveFloor": {
        "type": "number",
        "value": 0.3
      },
      "inactiveFloorDuringRoute": {
        "type": "number",
        "value": 0.18
      },
      "pressedOverlay": {
        "type": "number",
        "value": 0.08
      },
      "hoverOverlay": {
        "type": "number",
        "value": 0.04
      }
    },
    "component": {
      "button": {
        "height": {
          "type": "dimension",
          "value": "{size.button}"
        },
        "radius": {
          "type": "dimension",
          "value": "{radius.control}"
        },
        "paddingX": {
          "type": "dimension",
          "value": "{spacing.s20}"
        },
        "paddingY": {
          "type": "dimension",
          "value": "{spacing.s12}"
        },
        "background": {
          "type": "color",
          "value": "{color.action.primary}"
        },
        "foreground": {
          "type": "color",
          "value": "{color.text.inverse}"
        },
        "disabledBackground": {
          "type": "color",
          "value": "{color.action.disabled}"
        },
        "disabledForeground": {
          "type": "color",
          "value": "{color.action.disabledForeground}"
        }
      },
      "input": {
        "height": {
          "type": "dimension",
          "value": "{size.input}"
        },
        "radius": {
          "type": "dimension",
          "value": "{radius.control}"
        },
        "paddingX": {
          "type": "dimension",
          "value": "{spacing.s16}"
        },
        "background": {
          "type": "color",
          "value": "{color.background.surface}"
        },
        "border": {
          "type": "color",
          "value": "{color.border.control}"
        },
        "focusBorder": {
          "type": "color",
          "value": "{color.border.focus}"
        },
        "text": {
          "type": "color",
          "value": "{color.text.primary}"
        },
        "placeholder": {
          "type": "color",
          "value": "{color.text.placeholder}"
        },
        "errorBorder": {
          "type": "color",
          "value": "{color.status.danger}"
        }
      },
      "search": {
        "height": {
          "type": "dimension",
          "value": "{size.search}"
        },
        "radius": {
          "type": "dimension",
          "value": "{radius.control}"
        },
        "background": {
          "type": "color",
          "value": "{color.background.surface}"
        },
        "border": {
          "type": "color",
          "value": "{color.border.default}"
        },
        "icon": {
          "type": "color",
          "value": "{color.action.primary}"
        }
      },
      "card": {
        "radius": {
          "type": "dimension",
          "value": "{radius.card}"
        },
        "padding": {
          "type": "dimension",
          "value": "{spacing.s16}"
        },
        "gap": {
          "type": "dimension",
          "value": "{spacing.s12}"
        },
        "background": {
          "type": "color",
          "value": "{color.background.surface}"
        },
        "border": {
          "type": "color",
          "value": "{color.border.default}"
        }
      },
      "chip": {
        "height": {
          "type": "dimension",
          "value": 36
        },
        "touchHeight": {
          "type": "dimension",
          "value": "{size.touchTarget}"
        },
        "radius": {
          "type": "dimension",
          "value": "{radius.chip}"
        },
        "selectedBackground": {
          "type": "color",
          "value": "{color.action.primary}"
        },
        "selectedForeground": {
          "type": "color",
          "value": "{color.text.inverse}"
        },
        "background": {
          "type": "color",
          "value": "{color.background.surface}"
        },
        "foreground": {
          "type": "color",
          "value": "{color.text.primary}"
        },
        "border": {
          "type": "color",
          "value": "{color.border.default}"
        }
      },
      "sheet": {
        "radius": {
          "type": "dimension",
          "value": "{radius.sheet}"
        },
        "padding": {
          "type": "dimension",
          "value": "{spacing.s20}"
        },
        "background": {
          "type": "color",
          "value": "{color.background.surface}"
        },
        "handle": {
          "type": "color",
          "value": "{color.primitive.slate300}"
        }
      },
      "navigation": {
        "height": {
          "type": "dimension",
          "value": "{size.bottomNavigation}"
        },
        "icon": {
          "type": "dimension",
          "value": 23
        },
        "background": {
          "type": "color",
          "value": "{color.background.surface}"
        },
        "selected": {
          "type": "color",
          "value": "{color.action.primary}"
        },
        "selectedBackground": {
          "type": "color",
          "value": "{color.background.subtle}"
        },
        "unselected": {
          "type": "color",
          "value": "{color.text.secondary}"
        },
        "border": {
          "type": "color",
          "value": "{color.border.default}"
        }
      },
      "mapControl": {
        "size": {
          "type": "dimension",
          "value": "{size.mapControl}"
        },
        "radius": {
          "type": "dimension",
          "value": "{radius.control}"
        },
        "icon": {
          "type": "dimension",
          "value": "{size.iconLarge}"
        },
        "background": {
          "type": "color",
          "value": "{color.overlay.glass}"
        },
        "border": {
          "type": "color",
          "value": "{color.overlay.glassBorder}"
        },
        "foreground": {
          "type": "color",
          "value": "{color.action.primary}"
        }
      },
      "floorSelector": {
        "itemHeight": {
          "type": "dimension",
          "value": "{size.touchTarget}"
        },
        "radius": {
          "type": "dimension",
          "value": "{radius.control}"
        },
        "selectedBackground": {
          "type": "color",
          "value": "{color.action.primary}"
        },
        "selectedForeground": {
          "type": "color",
          "value": "{color.text.inverse}"
        },
        "background": {
          "type": "color",
          "value": "{color.background.surface}"
        },
        "foreground": {
          "type": "color",
          "value": "{color.text.heading}"
        }
      },
      "badge": {
        "height": {
          "type": "dimension",
          "value": 24
        },
        "radius": {
          "type": "dimension",
          "value": "{radius.chip}"
        },
        "paddingX": {
          "type": "dimension",
          "value": "{spacing.s8}"
        },
        "icon": {
          "type": "dimension",
          "value": "{size.iconSmall}"
        }
      },
      "state": {
        "loading": {
          "type": "color",
          "value": "{color.action.primary}"
        },
        "emptyIcon": {
          "type": "color",
          "value": "{color.text.secondary}"
        },
        "error": {
          "type": "color",
          "value": "{color.status.danger}"
        },
        "demoBackground": {
          "type": "color",
          "value": "{color.status.infoBackground}"
        },
        "demoForeground": {
          "type": "color",
          "value": "{color.status.info}"
        }
      }
    }
  }
}


```

# PHỤ LỤC B — FLUTTER TOKENS

```dart
// GENERATED from wayflo-sky-glass.tokens.json v1.0.0.
// Regenerate with: node generate-tokens.cjs
// Dimensions are logical pixels. Styles inherit the app font family.
import 'package:flutter/material.dart';

abstract final class WfColors {
  static const primitiveWhite = Color(0xFFFFFFFF);
  static const primitiveBlue50 = Color(0xFFEFF6FF);
  static const primitiveBlue100 = Color(0xFFDBEAFE);
  static const primitiveBlue200 = Color(0xFFBFDBFE);
  static const primitiveBlue300 = Color(0xFF93C5FD);
  static const primitiveBlue400 = Color(0xFF60A5FA);
  static const primitiveBlue500 = Color(0xFF3B82F6);
  static const primitiveBlue600 = Color(0xFF2563EB);
  static const primitiveBlue700 = Color(0xFF1D4ED8);
  static const primitiveBlue800 = Color(0xFF1E40AF);
  static const primitiveBlue900 = Color(0xFF1E3A8A);
  static const primitiveSlate50 = Color(0xFFF8FAFC);
  static const primitiveSlate100 = Color(0xFFF1F5F9);
  static const primitiveSlate200 = Color(0xFFE2E8F0);
  static const primitiveSlate300 = Color(0xFFCBD5E1);
  static const primitiveSlate500 = Color(0xFF64748B);
  static const primitiveSlate600 = Color(0xFF475569);
  static const primitiveSlate700 = Color(0xFF334155);
  static const primitiveSlate900 = Color(0xFF0F172A);
  static const backgroundPage = Color(0xFFF6FAFF);
  static const backgroundSurface = Color(0xFFFFFFFF);
  static const backgroundSubtle = Color(0xFFEFF6FF);
  static const backgroundViewer = Color(0xFFEDF5FE);
  static const backgroundSelected = Color(0xFFDBEAFE);
  static const backgroundDisabled = Color(0xFFE2E8F0);
  static const textHeading = Color(0xFF101B3B);
  static const textPrimary = Color(0xFF243454);
  static const textSecondary = Color(0xFF526481);
  static const textMuted = Color(0xFF62728C);
  static const textInverse = Color(0xFFFFFFFF);
  static const textLink = Color(0xFF1D4ED8);
  static const textDisabled = Color(0xFF64748B);
  static const textPlaceholder = Color(0xFF62728C);
  static const brandAccent = Color(0xFF3B82F6);
  static const actionPrimary = Color(0xFF2563EB);
  static const actionHover = Color(0xFF1D4ED8);
  static const actionPressed = Color(0xFF1E40AF);
  static const actionForeground = Color(0xFFFFFFFF);
  static const actionDisabled = Color(0xFFE2E8F0);
  static const actionDisabledForeground = Color(0xFF64748B);
  static const borderSubtle = Color(0xFFE7EFF9);
  static const borderDefault = Color(0xFFD6E4F5);
  static const borderControl = Color(0xFF7C91B0);
  static const borderFocus = Color(0xFF2563EB);
  static const statusSuccess = Color(0xFF15803D);
  static const statusSuccessBackground = Color(0xFFF0FDF4);
  static const statusSuccessBorder = Color(0xFFBBF7D0);
  static const statusWarning = Color(0xFF92400E);
  static const statusWarningBackground = Color(0xFFFFFBEB);
  static const statusWarningBorder = Color(0xFFFDE68A);
  static const statusDanger = Color(0xFFB91C1C);
  static const statusDangerBackground = Color(0xFFFEF2F2);
  static const statusDangerBorder = Color(0xFFFECACA);
  static const statusInfo = Color(0xFF1D4ED8);
  static const statusInfoBackground = Color(0xFFEFF6FF);
  static const statusInfoBorder = Color(0xFFBFDBFE);
  static const overlayScrim = Color(0x66101B3B);
  static const overlayGlass = Color(0xE0FFFFFF);
  static const overlayGlassBorder = Color(0xEBFFFFFF);
  static const mapBackground = Color(0xFFF6F9FE);
  static const mapWater = Color(0xFFCFE5FC);
  static const mapPark = Color(0xFFEAF5F0);
  static const mapLand = Color(0xFFF0F4FA);
  static const mapBuilding = Color(0xFFE2EAF5);
  static const mapPin = Color(0xFF2563EB);
  static const mapUser = Color(0xFF3B82F6);
  static const mapRoute = Color(0xFF2563EB);
  static const mapRouteHalo = Color(0xFFFFFFFF);
  static const mapOrigin = Color(0xFF15803D);
  static const mapDestination = Color(0xFFC2410C);
  static const mapBlocked = Color(0xFFB91C1C);
  static const sceneBackground = Color(0xFFEDF5FE);
  static const sceneFloor = Color(0xFFE4EFF8);
  static const sceneWall = Color(0xFFCAD6E2);
  static const sceneWallEdge = Color(0xFF64748B);
  static const sceneRoom = Color(0xFFD6EAFE);
  static const sceneRoomSelected = Color(0xFF60A5FA);
  static const sceneRoute = Color(0xFF2563EB);
  static const sceneRouteHalo = Color(0xFFFFFFFF);
  static const sceneConnector = Color(0xFF7C3AED);
  static const sceneElevator = Color(0xFF7C3AED);
  static const sceneStair = Color(0xFF92400E);
  static const sceneEscalator = Color(0xFF0369A1);
  static const sceneRestroom = Color(0xFF475569);
  static const sceneBlocked = Color(0xFFB91C1C);
}

abstract final class WfSpace {
  static const double s0 = 0.0;
  static const double s2 = 2.0;
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s28 = 28.0;
  static const double s32 = 32.0;
  static const double s40 = 40.0;
  static const double s48 = 48.0;
  static const double s64 = 64.0;
}

abstract final class WfRadius {
  static const double small = 8.0;
  static const double chip = 12.0;
  static const double control = 14.0;
  static const double card = 20.0;
  static const double dialog = 24.0;
  static const double sheet = 28.0;
  static const double pill = 9999.0;
}

abstract final class WfSize {
  static const double pageGutter = 20.0;
  static const double compactGutter = 16.0;
  static const double touchTarget = 48.0;
  static const double button = 48.0;
  static const double input = 52.0;
  static const double search = 52.0;
  static const double iconSmall = 16.0;
  static const double iconMedium = 20.0;
  static const double iconLarge = 24.0;
  static const double iconHero = 32.0;
  static const double mapPin = 40.0;
  static const double mapControl = 48.0;
  static const double avatar = 64.0;
  static const double appBar = 64.0;
  static const double bottomNavigation = 72.0;
  static const double dragHandleWidth = 36.0;
  static const double dragHandleHeight = 4.0;
  static const double border = 1.0;
  static const double focusBorder = 2.0;
  static const double focusRing = 3.0;
  static const double focusOffset = 3.0;
  static const double glassBlur = 16.0;
  static const double routeWidth = 4.0;
  static const double routeHaloWidth = 8.0;
}

abstract final class WfType {
  static const display = TextStyle(fontSize: 32.0, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -0.7, color: Color(0xFF101B3B));
  static const pageTitle = TextStyle(fontSize: 26.0, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: Color(0xFF101B3B));
  static const appBar = TextStyle(fontSize: 18.0, height: 1.35, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: Color(0xFF101B3B));
  static const sectionTitle = TextStyle(fontSize: 20.0, height: 1.3, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: Color(0xFF101B3B));
  static const cardTitle = TextStyle(fontSize: 16.0, height: 1.4, fontWeight: FontWeight.w600, letterSpacing: 0.0, color: Color(0xFF101B3B));
  static const body = TextStyle(fontSize: 16.0, height: 1.5, fontWeight: FontWeight.w400, letterSpacing: 0.0, color: Color(0xFF243454));
  static const bodySmall = TextStyle(fontSize: 14.0, height: 1.5, fontWeight: FontWeight.w400, letterSpacing: 0.0, color: Color(0xFF526481));
  static const label = TextStyle(fontSize: 14.0, height: 1.4, fontWeight: FontWeight.w600, letterSpacing: 0.0, color: Color(0xFF243454));
  static const caption = TextStyle(fontSize: 12.0, height: 1.45, fontWeight: FontWeight.w500, letterSpacing: 0.0, color: Color(0xFF526481));
  static const navigation = TextStyle(fontSize: 11.0, height: 1.3, fontWeight: FontWeight.w600, letterSpacing: 0.0, color: Color(0xFF526481));
  static const button = TextStyle(fontSize: 14.0, height: 1.4, fontWeight: FontWeight.w600, letterSpacing: 0.0, color: Color(0xFFFFFFFF));
}

abstract final class WfMotion {
  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 180);
  static const slow = Duration(milliseconds: 320);
  static const camera = Duration(milliseconds: 700);
  static const ease = Cubic(0.2, 0.0, 0.0, 1.0);
  static const easeOut = Cubic(0.16, 1.0, 0.3, 1.0);
}

abstract final class WfShadows {
  static const card = <BoxShadow>[BoxShadow(color: Color(0x0A101B3B), blurRadius: 12.0, spreadRadius: 0.0, offset: Offset(0.0, 4.0))];
  static const floating = <BoxShadow>[BoxShadow(color: Color(0x1F1F4780), blurRadius: 24.0, spreadRadius: 0.0, offset: Offset(0.0, 8.0))];
  static const sheet = <BoxShadow>[BoxShadow(color: Color(0x14101B3B), blurRadius: 32.0, spreadRadius: 0.0, offset: Offset(0.0, -8.0))];
  static const primary = <BoxShadow>[BoxShadow(color: Color(0x2E2563EB), blurRadius: 20.0, spreadRadius: 0.0, offset: Offset(0.0, 8.0))];
}

abstract final class WfOpacity {
  static const double inactiveFloor = 0.3;
  static const double inactiveFloorDuringRoute = 0.18;
  static const double pressedOverlay = 0.08;
  static const double hoverOverlay = 0.04;
}

abstract final class WfComponent {
  static const double buttonHeight = 48.0;
  static const double buttonRadius = 14.0;
  static const double buttonPaddingX = 20.0;
  static const double buttonPaddingY = 12.0;
  static const buttonBackground = Color(0xFF2563EB);
  static const buttonForeground = Color(0xFFFFFFFF);
  static const buttonDisabledBackground = Color(0xFFE2E8F0);
  static const buttonDisabledForeground = Color(0xFF64748B);
  static const double inputHeight = 52.0;
  static const double inputRadius = 14.0;
  static const double inputPaddingX = 16.0;
  static const inputBackground = Color(0xFFFFFFFF);
  static const inputBorder = Color(0xFF7C91B0);
  static const inputFocusBorder = Color(0xFF2563EB);
  static const inputText = Color(0xFF243454);
  static const inputPlaceholder = Color(0xFF62728C);
  static const inputErrorBorder = Color(0xFFB91C1C);
  static const double searchHeight = 52.0;
  static const double searchRadius = 14.0;
  static const searchBackground = Color(0xFFFFFFFF);
  static const searchBorder = Color(0xFFD6E4F5);
  static const searchIcon = Color(0xFF2563EB);
  static const double cardRadius = 20.0;
  static const double cardPadding = 16.0;
  static const double cardGap = 12.0;
  static const cardBackground = Color(0xFFFFFFFF);
  static const cardBorder = Color(0xFFD6E4F5);
  static const double chipHeight = 36.0;
  static const double chipTouchHeight = 48.0;
  static const double chipRadius = 12.0;
  static const chipSelectedBackground = Color(0xFF2563EB);
  static const chipSelectedForeground = Color(0xFFFFFFFF);
  static const chipBackground = Color(0xFFFFFFFF);
  static const chipForeground = Color(0xFF243454);
  static const chipBorder = Color(0xFFD6E4F5);
  static const double sheetRadius = 28.0;
  static const double sheetPadding = 20.0;
  static const sheetBackground = Color(0xFFFFFFFF);
  static const sheetHandle = Color(0xFFCBD5E1);
  static const double navigationHeight = 72.0;
  static const double navigationIcon = 23.0;
  static const navigationBackground = Color(0xFFFFFFFF);
  static const navigationSelected = Color(0xFF2563EB);
  static const navigationSelectedBackground = Color(0xFFEFF6FF);
  static const navigationUnselected = Color(0xFF526481);
  static const navigationBorder = Color(0xFFD6E4F5);
  static const double mapControlSize = 48.0;
  static const double mapControlRadius = 14.0;
  static const double mapControlIcon = 24.0;
  static const mapControlBackground = Color(0xE0FFFFFF);
  static const mapControlBorder = Color(0xEBFFFFFF);
  static const mapControlForeground = Color(0xFF2563EB);
  static const double floorSelectorItemHeight = 48.0;
  static const double floorSelectorRadius = 14.0;
  static const floorSelectorSelectedBackground = Color(0xFF2563EB);
  static const floorSelectorSelectedForeground = Color(0xFFFFFFFF);
  static const floorSelectorBackground = Color(0xFFFFFFFF);
  static const floorSelectorForeground = Color(0xFF101B3B);
  static const double badgeHeight = 24.0;
  static const double badgeRadius = 12.0;
  static const double badgePaddingX = 8.0;
  static const double badgeIcon = 16.0;
  static const stateLoading = Color(0xFF2563EB);
  static const stateEmptyIcon = Color(0xFF526481);
  static const stateError = Color(0xFFB91C1C);
  static const stateDemoBackground = Color(0xFFEFF6FF);
  static const stateDemoForeground = Color(0xFF1D4ED8);
}


```

# PHỤ LỤC C — CSS TOKENS CHO WEB / VIEWER

```css
/* GENERATED from wayflo-sky-glass.tokens.json v1.0.0. */
:root {
  color-scheme: light;
  --wf-font-sans: 'Inter', system-ui, -apple-system, 'Segoe UI', sans-serif;
  --wf-color-primitive-white: #FFFFFF;
  --wf-color-primitive-blue50: #EFF6FF;
  --wf-color-primitive-blue100: #DBEAFE;
  --wf-color-primitive-blue200: #BFDBFE;
  --wf-color-primitive-blue300: #93C5FD;
  --wf-color-primitive-blue400: #60A5FA;
  --wf-color-primitive-blue500: #3B82F6;
  --wf-color-primitive-blue600: #2563EB;
  --wf-color-primitive-blue700: #1D4ED8;
  --wf-color-primitive-blue800: #1E40AF;
  --wf-color-primitive-blue900: #1E3A8A;
  --wf-color-primitive-slate50: #F8FAFC;
  --wf-color-primitive-slate100: #F1F5F9;
  --wf-color-primitive-slate200: #E2E8F0;
  --wf-color-primitive-slate300: #CBD5E1;
  --wf-color-primitive-slate500: #64748B;
  --wf-color-primitive-slate600: #475569;
  --wf-color-primitive-slate700: #334155;
  --wf-color-primitive-slate900: #0F172A;
  --wf-color-background-page: #F6FAFF;
  --wf-color-background-surface: var(--wf-color-primitive-white);
  --wf-color-background-subtle: var(--wf-color-primitive-blue50);
  --wf-color-background-viewer: #EDF5FE;
  --wf-color-background-selected: var(--wf-color-primitive-blue100);
  --wf-color-background-disabled: var(--wf-color-primitive-slate200);
  --wf-color-text-heading: #101B3B;
  --wf-color-text-primary: #243454;
  --wf-color-text-secondary: #526481;
  --wf-color-text-muted: #62728C;
  --wf-color-text-inverse: var(--wf-color-primitive-white);
  --wf-color-text-link: var(--wf-color-primitive-blue700);
  --wf-color-text-disabled: var(--wf-color-primitive-slate500);
  --wf-color-text-placeholder: #62728C;
  --wf-color-brand-accent: var(--wf-color-primitive-blue500);
  --wf-color-action-primary: var(--wf-color-primitive-blue600);
  --wf-color-action-hover: var(--wf-color-primitive-blue700);
  --wf-color-action-pressed: var(--wf-color-primitive-blue800);
  --wf-color-action-foreground: var(--wf-color-text-inverse);
  --wf-color-action-disabled: var(--wf-color-background-disabled);
  --wf-color-action-disabled-foreground: var(--wf-color-text-disabled);
  --wf-color-border-subtle: #E7EFF9;
  --wf-color-border-default: #D6E4F5;
  --wf-color-border-control: #7C91B0;
  --wf-color-border-focus: var(--wf-color-action-primary);
  --wf-color-status-success: #15803D;
  --wf-color-status-success-background: #F0FDF4;
  --wf-color-status-success-border: #BBF7D0;
  --wf-color-status-warning: #92400E;
  --wf-color-status-warning-background: #FFFBEB;
  --wf-color-status-warning-border: #FDE68A;
  --wf-color-status-danger: #B91C1C;
  --wf-color-status-danger-background: #FEF2F2;
  --wf-color-status-danger-border: #FECACA;
  --wf-color-status-info: #1D4ED8;
  --wf-color-status-info-background: #EFF6FF;
  --wf-color-status-info-border: #BFDBFE;
  --wf-color-overlay-scrim: #101B3B66;
  --wf-color-overlay-glass: #FFFFFFE0;
  --wf-color-overlay-glass-border: #FFFFFFEB;
  --wf-color-map-background: #F6F9FE;
  --wf-color-map-water: #CFE5FC;
  --wf-color-map-park: #EAF5F0;
  --wf-color-map-land: #F0F4FA;
  --wf-color-map-building: #E2EAF5;
  --wf-color-map-pin: var(--wf-color-action-primary);
  --wf-color-map-user: var(--wf-color-primitive-blue500);
  --wf-color-map-route: var(--wf-color-action-primary);
  --wf-color-map-route-halo: var(--wf-color-primitive-white);
  --wf-color-map-origin: #15803D;
  --wf-color-map-destination: #C2410C;
  --wf-color-map-blocked: var(--wf-color-status-danger);
  --wf-color-scene-background: var(--wf-color-background-viewer);
  --wf-color-scene-floor: #E4EFF8;
  --wf-color-scene-wall: #CAD6E2;
  --wf-color-scene-wall-edge: #64748B;
  --wf-color-scene-room: #D6EAFE;
  --wf-color-scene-room-selected: #60A5FA;
  --wf-color-scene-route: var(--wf-color-map-route);
  --wf-color-scene-route-halo: var(--wf-color-map-route-halo);
  --wf-color-scene-connector: #7C3AED;
  --wf-color-scene-elevator: #7C3AED;
  --wf-color-scene-stair: #92400E;
  --wf-color-scene-escalator: #0369A1;
  --wf-color-scene-restroom: #475569;
  --wf-color-scene-blocked: var(--wf-color-status-danger);
  --wf-spacing-s0: 0px;
  --wf-spacing-s2: 2px;
  --wf-spacing-s4: 4px;
  --wf-spacing-s8: 8px;
  --wf-spacing-s12: 12px;
  --wf-spacing-s16: 16px;
  --wf-spacing-s20: 20px;
  --wf-spacing-s24: 24px;
  --wf-spacing-s28: 28px;
  --wf-spacing-s32: 32px;
  --wf-spacing-s40: 40px;
  --wf-spacing-s48: 48px;
  --wf-spacing-s64: 64px;
  --wf-radius-small: 8px;
  --wf-radius-chip: 12px;
  --wf-radius-control: 14px;
  --wf-radius-card: 20px;
  --wf-radius-dialog: 24px;
  --wf-radius-sheet: 28px;
  --wf-radius-pill: 9999px;
  --wf-size-page-gutter: var(--wf-spacing-s20);
  --wf-size-compact-gutter: var(--wf-spacing-s16);
  --wf-size-touch-target: 48px;
  --wf-size-button: 48px;
  --wf-size-input: 52px;
  --wf-size-search: 52px;
  --wf-size-icon-small: 16px;
  --wf-size-icon-medium: 20px;
  --wf-size-icon-large: 24px;
  --wf-size-icon-hero: 32px;
  --wf-size-map-pin: 40px;
  --wf-size-map-control: 48px;
  --wf-size-avatar: 64px;
  --wf-size-app-bar: 64px;
  --wf-size-bottom-navigation: 72px;
  --wf-size-drag-handle-width: 36px;
  --wf-size-drag-handle-height: 4px;
  --wf-size-border: 1px;
  --wf-size-focus-border: 2px;
  --wf-size-focus-ring: 3px;
  --wf-size-focus-offset: 3px;
  --wf-size-glass-blur: 16px;
  --wf-size-route-width: 4px;
  --wf-size-route-halo-width: 8px;
  --wf-typography-display-font-size: 32px;
  --wf-typography-display-height: 1.2;
  --wf-typography-display-weight: 800;
  --wf-typography-display-letter-spacing: -0.7px;
  --wf-typography-display-color: var(--wf-color-text-heading);
  --wf-typography-page-title-font-size: 26px;
  --wf-typography-page-title-height: 1.25;
  --wf-typography-page-title-weight: 700;
  --wf-typography-page-title-letter-spacing: -0.4px;
  --wf-typography-page-title-color: var(--wf-color-text-heading);
  --wf-typography-app-bar-font-size: 18px;
  --wf-typography-app-bar-height: 1.35;
  --wf-typography-app-bar-weight: 700;
  --wf-typography-app-bar-letter-spacing: -0.2px;
  --wf-typography-app-bar-color: var(--wf-color-text-heading);
  --wf-typography-section-title-font-size: 20px;
  --wf-typography-section-title-height: 1.3;
  --wf-typography-section-title-weight: 700;
  --wf-typography-section-title-letter-spacing: -0.3px;
  --wf-typography-section-title-color: var(--wf-color-text-heading);
  --wf-typography-card-title-font-size: 16px;
  --wf-typography-card-title-height: 1.4;
  --wf-typography-card-title-weight: 600;
  --wf-typography-card-title-letter-spacing: 0px;
  --wf-typography-card-title-color: var(--wf-color-text-heading);
  --wf-typography-body-font-size: 16px;
  --wf-typography-body-height: 1.5;
  --wf-typography-body-weight: 400;
  --wf-typography-body-letter-spacing: 0px;
  --wf-typography-body-color: var(--wf-color-text-primary);
  --wf-typography-body-small-font-size: 14px;
  --wf-typography-body-small-height: 1.5;
  --wf-typography-body-small-weight: 400;
  --wf-typography-body-small-letter-spacing: 0px;
  --wf-typography-body-small-color: var(--wf-color-text-secondary);
  --wf-typography-label-font-size: 14px;
  --wf-typography-label-height: 1.4;
  --wf-typography-label-weight: 600;
  --wf-typography-label-letter-spacing: 0px;
  --wf-typography-label-color: var(--wf-color-text-primary);
  --wf-typography-caption-font-size: 12px;
  --wf-typography-caption-height: 1.45;
  --wf-typography-caption-weight: 500;
  --wf-typography-caption-letter-spacing: 0px;
  --wf-typography-caption-color: var(--wf-color-text-secondary);
  --wf-typography-navigation-font-size: 11px;
  --wf-typography-navigation-height: 1.3;
  --wf-typography-navigation-weight: 600;
  --wf-typography-navigation-letter-spacing: 0px;
  --wf-typography-navigation-color: var(--wf-color-text-secondary);
  --wf-typography-button-font-size: 14px;
  --wf-typography-button-height: 1.4;
  --wf-typography-button-weight: 600;
  --wf-typography-button-letter-spacing: 0px;
  --wf-typography-button-color: var(--wf-color-text-inverse);
  --wf-motion-fast: 120ms;
  --wf-motion-normal: 180ms;
  --wf-motion-slow: 320ms;
  --wf-motion-camera: 700ms;
  --wf-motion-ease: cubic-bezier(0.2, 0, 0, 1);
  --wf-motion-ease-out: cubic-bezier(0.16, 1, 0.3, 1);
  --wf-shadow-card: 0px 4px 12px 0px #101B3B0A;
  --wf-shadow-floating: 0px 8px 24px 0px #1F47801F;
  --wf-shadow-sheet: 0px -8px 32px 0px #101B3B14;
  --wf-shadow-primary: 0px 8px 20px 0px #2563EB2E;
  --wf-opacity-inactive-floor: 0.3;
  --wf-opacity-inactive-floor-during-route: 0.18;
  --wf-opacity-pressed-overlay: 0.08;
  --wf-opacity-hover-overlay: 0.04;
  --wf-component-button-height: var(--wf-size-button);
  --wf-component-button-radius: var(--wf-radius-control);
  --wf-component-button-padding-x: var(--wf-spacing-s20);
  --wf-component-button-padding-y: var(--wf-spacing-s12);
  --wf-component-button-background: var(--wf-color-action-primary);
  --wf-component-button-foreground: var(--wf-color-text-inverse);
  --wf-component-button-disabled-background: var(--wf-color-action-disabled);
  --wf-component-button-disabled-foreground: var(--wf-color-action-disabled-foreground);
  --wf-component-input-height: var(--wf-size-input);
  --wf-component-input-radius: var(--wf-radius-control);
  --wf-component-input-padding-x: var(--wf-spacing-s16);
  --wf-component-input-background: var(--wf-color-background-surface);
  --wf-component-input-border: var(--wf-color-border-control);
  --wf-component-input-focus-border: var(--wf-color-border-focus);
  --wf-component-input-text: var(--wf-color-text-primary);
  --wf-component-input-placeholder: var(--wf-color-text-placeholder);
  --wf-component-input-error-border: var(--wf-color-status-danger);
  --wf-component-search-height: var(--wf-size-search);
  --wf-component-search-radius: var(--wf-radius-control);
  --wf-component-search-background: var(--wf-color-background-surface);
  --wf-component-search-border: var(--wf-color-border-default);
  --wf-component-search-icon: var(--wf-color-action-primary);
  --wf-component-card-radius: var(--wf-radius-card);
  --wf-component-card-padding: var(--wf-spacing-s16);
  --wf-component-card-gap: var(--wf-spacing-s12);
  --wf-component-card-background: var(--wf-color-background-surface);
  --wf-component-card-border: var(--wf-color-border-default);
  --wf-component-chip-height: 36px;
  --wf-component-chip-touch-height: var(--wf-size-touch-target);
  --wf-component-chip-radius: var(--wf-radius-chip);
  --wf-component-chip-selected-background: var(--wf-color-action-primary);
  --wf-component-chip-selected-foreground: var(--wf-color-text-inverse);
  --wf-component-chip-background: var(--wf-color-background-surface);
  --wf-component-chip-foreground: var(--wf-color-text-primary);
  --wf-component-chip-border: var(--wf-color-border-default);
  --wf-component-sheet-radius: var(--wf-radius-sheet);
  --wf-component-sheet-padding: var(--wf-spacing-s20);
  --wf-component-sheet-background: var(--wf-color-background-surface);
  --wf-component-sheet-handle: var(--wf-color-primitive-slate300);
  --wf-component-navigation-height: var(--wf-size-bottom-navigation);
  --wf-component-navigation-icon: 23px;
  --wf-component-navigation-background: var(--wf-color-background-surface);
  --wf-component-navigation-selected: var(--wf-color-action-primary);
  --wf-component-navigation-selected-background: var(--wf-color-background-subtle);
  --wf-component-navigation-unselected: var(--wf-color-text-secondary);
  --wf-component-navigation-border: var(--wf-color-border-default);
  --wf-component-map-control-size: var(--wf-size-map-control);
  --wf-component-map-control-radius: var(--wf-radius-control);
  --wf-component-map-control-icon: var(--wf-size-icon-large);
  --wf-component-map-control-background: var(--wf-color-overlay-glass);
  --wf-component-map-control-border: var(--wf-color-overlay-glass-border);
  --wf-component-map-control-foreground: var(--wf-color-action-primary);
  --wf-component-floor-selector-item-height: var(--wf-size-touch-target);
  --wf-component-floor-selector-radius: var(--wf-radius-control);
  --wf-component-floor-selector-selected-background: var(--wf-color-action-primary);
  --wf-component-floor-selector-selected-foreground: var(--wf-color-text-inverse);
  --wf-component-floor-selector-background: var(--wf-color-background-surface);
  --wf-component-floor-selector-foreground: var(--wf-color-text-heading);
  --wf-component-badge-height: 24px;
  --wf-component-badge-radius: var(--wf-radius-chip);
  --wf-component-badge-padding-x: var(--wf-spacing-s8);
  --wf-component-badge-icon: var(--wf-size-icon-small);
  --wf-component-state-loading: var(--wf-color-action-primary);
  --wf-component-state-empty-icon: var(--wf-color-text-secondary);
  --wf-component-state-error: var(--wf-color-status-danger);
  --wf-component-state-demo-background: var(--wf-color-status-info-background);
  --wf-component-state-demo-foreground: var(--wf-color-status-info);
}
@media (prefers-reduced-motion: reduce) {
  :root {
    --wf-motion-fast: 0ms;
    --wf-motion-normal: 0ms;
    --wf-motion-slow: 0ms;
    --wf-motion-camera: 0ms;
  }
}


```

# NGUYÊN TẮC THIẾT KẾ WEB / VIEWER

- Responsive theo không gian thực của container, không thu nhỏ nguyên trang desktop để nhét vào điện thoại.
- Nội dung thông thường flow/scroll; canvas 3D nhận vùng còn lại. Không dùng 100vh gây che nội dung khi bàn phím mở; dùng viewport động khi phù hợp.
- Semantic HTML cho button/input/heading; label luôn hiển thị, focus-visible rõ, thứ tự bàn phím hợp lý.
- Không chỉ dùng hover; mọi hành động phải dùng được với touch và keyboard.
- Glass có nền đặc fallback. Không đặt chữ mờ trên ảnh/map không kiểm soát contrast.
- Overlay không tương tác không chặn pointer của canvas; button và sheet chỉ chiếm vùng chạm thật.
- CSS viewer dùng cùng semantic palette với Flutter; map provider và scene lighting vẫn cần visual QA riêng.
- Lottie, ảnh lớn, shadow và blur tôn trọng reduced motion và ngân sách mobile.
- Không bọc chức năng chưa có backend bằng thông báo thành công giả; giữ nhãn demo/preview/sắp có.
- Không đổi schema/API/quyền truy cập trong task thay giao diện nếu chưa thuộc phạm vi được yêu cầu.

# ĐỢT TRIỂN KHAI ĐẦU TIÊN

Phạm vi: 01 Splash, 02 Chào mừng, 03 Đăng nhập, 04 Đăng ký. Dùng asset và luồng đang có; token dùng semantic, giữ validation, email OTP, Google login và phân nhánh role.

Mỗi đợt: kiểm tra diff hiện tại -> chỉnh UI có phạm vi -> format/analyze/test phù hợp -> kiểm tra layout màn hẹp/chữ lớn -> ghi kết quả thực tế. Không khẳng định giống ảnh tuyệt đối nếu chưa render kiểm tra.

