# Chạy Android: chọn đúng một cấu hình

`API_BASE_URL` được đọc lúc build, không đổi theo Wi-Fi hay biến shell khi APK đang chạy. Sửa JSON cần build/chạy lại. Không ghép file Wi-Fi với một `--dart-define=API_BASE_URL` khác.

| Chế độ | File local (không commit) | Backend | Lưu ý |
| --- | --- | --- | --- |
| Điện thoại USB | `env/android-usb.json` | `http://localhost:8080` | Cần `adb reverse`; kết nối lại USB có thể phải chạy lại |
| Android Emulator | `env/android-emulator.json` | `http://10.0.2.2:8080` | Không dùng localhost của emulator |
| Điện thoại Wi-Fi | `env/android-wifi.json` | IP LAN của máy chạy BE | Cùng mạng, BE bind LAN, firewall cho phép; không cần reverse |
| Production | `env/production.json` | HTTPS thật | Không dùng IP LAN/HTTP; chưa có URL production được cấp trong task này |

Copy file `*.example.json` tương ứng, bỏ `.example` khỏi tên, điền Goong keys local. Không commit các file chứa keys. Các example không có keys thật; địa chỉ Wi-Fi và production trong example chỉ là placeholder.

## Lệnh PowerShell

Flutter và adb cần có trong PATH, hoặc truyền đường dẫn bằng `-FlutterCommand` / `-AdbCommand`.

```powershell
# Chỉ kiểm tra cấu hình, không gọi BE và không build
./scripts/android.ps1 -Mode usb -Action check

# Điện thoại USB: script tự tạo adb reverse đúng port trước khi chạy
./scripts/android.ps1 -Mode usb -DeviceId 16729b3d

# Wi-Fi: dùng đúng IP máy BE trong android-wifi.json
./scripts/android.ps1 -Mode wifi -DeviceId 16729b3d

# Emulator
./scripts/android.ps1 -Mode emulator

# Build APK debug để test / production HTTPS
./scripts/android.ps1 -Mode usb -Action build -DeviceId 16729b3d
./scripts/android.ps1 -Mode production -Action build
```

VS Code đã có 4 launch profile tương ứng. Riêng profile USB cần chạy `adb -s <device> reverse tcp:8080 tcp:8080` trước mỗi lần mất tunnel; chạy bằng script sẽ tự làm việc này. Chọn profile không tự thay đổi APK đã cài.

Android debug cho phép HTTP local. Release chủ động chặn cleartext; XML demo cũ không còn được release manifest tham chiếu. Không dùng release APK để test backend HTTP local.

## Tìm cấu hình/tích hợp trong source

- URL và endpoint: `lib/core/constants/api_constants.dart`.
- Dio/timeouts/token interceptor: `lib/core/network/dio_client.dart`, `lib/core/network/interceptors/auth_interceptor.dart`.
- Dependencies: `lib/app/di/app_dependencies.dart`.
- Danh sách/filter/detail POI: `lib/features/building/data/datasources/building_poi_source.dart`.
- Ảnh/brand/rating POI: `lib/features/building/data/models/poi_metadata.dart`; gallery: `lib/features/building/presentation/widgets/poi_gallery.dart`.
- Sự kiện đã công bố: `lib/features/visitor/data/visitor_event_source.dart`. Home truyền danh sách tòa nhà đã tải; nếu trống trang sự kiện đọc danh sách tòa nhà từ BE. Nhiều tòa nhà tải tối đa 4 request đồng thời, giữ kết quả thành công và báo phần lỗi.
- Route preference: `UserPreferences`, `UserPreferencesModel`, `PersonalizationRemoteDataSource`; chỉ gửi FASTEST, ACCESSIBLE, FEWEST_TRANSFERS. Mã cũ/không biết fallback FASTEST theo logic route hiện có, không tự suy đoán ELEVATOR là ACCESSIBLE.

## Giới hạn contract hiện có

- Không mở thêm quyền Staff vào events/live hoặc PATCH POI.
- Sự kiện chi tiết dùng feed, địa điểm tổ chức đọc scoped POI GET, không gọi endpoint quản trị sự kiện.
- Global POI chưa được BE trả đủ buildingName/floorName: không dùng UUID thay tên hoặc đoán tòa nhà. Danh sách trong tòa nhà truyền context đã biết.
- Map POI DTO chưa có images: gallery mới áp dụng danh sách/chi tiết POI, không bịa ảnh trong map sheet.
- Chat, ưu đãi, báo cáo sự cố Visitor và push vẫn là demo/chưa có HTTP contract, ngoài 5 mục này.
