# Sổ việc

Ứng dụng Android ghi việc cần làm bằng tiếng Việt, dễ dùng cho người lớn tuổi: chữ to, nút lớn, có cả lịch dương và lịch âm. Package cố định **vn.bannie.nhac_viec**, APK **nhac-viec.apk**.

## Tính năng

- **Xưng hô tùy chỉnh**: lần đầu mở, ứng dụng hỏi nên gọi người dùng là gì (ví dụ Bà, Cô Lan, Anh Tuấn; để trống thì gọi "bạn") và tự xưng là gì (con, cháu, em hoặc mình). Có thể đổi trong Cài đặt → Xưng hô. Dùng trong lời chào, tiêu đề màn hình, thông báo ("Bà ơi, đến giờ rồi ạ") và lời của trợ lý AI.
- **Hôm nay**: lời chào theo cách xưng hô, **tờ lịch** giống lịch bloc treo tường (số ngày lớn, thứ, ngày âm, can chi, hoàng đạo) trên nền tranh vẽ thay đổi theo ngày (núi, sen, tre, biển, hoa mai, ruộng bậc thang; trăng vào ngày Rằm và mùng Một). Sau đó là việc quá hạn, việc hôm nay và 7 ngày tới; việc lặp lại chỉ ghi một lần ở mục Sắp tới. Chạm vòng tròn lớn để đánh dấu xong (có Hoàn tác).
- **Lịch âm dương**: tháng dương có ngày âm nhỏ bên dưới; tháng âm chỉ hiện âm lịch (kể cả tháng nhuận, tháng đủ/thiếu). Rằm và mùng Một tô đỏ, chấm màu cho biết ngày đó có việc thuộc nhóm nào.
- **Xem ngày tốt xấu**: can chi ngày, tháng, năm; tiết khí; ngày hoàng đạo hay hắc đạo; 12 trực với việc nên làm và nên kiêng; giờ hoàng đạo; tuổi xung; và ngày đó hợp hay xung với tuổi của mình (nhập năm sinh). Mang tính tham khảo.
- **Nhóm việc bằng biểu tượng**: 7 nhóm có sẵn (Sức khỏe, Gia đình, Đi chợ & nhà cửa, Giỗ lễ & chùa, Hẹn & gặp gỡ, Tiền nong, Việc khác). Có thể tạo hoặc sửa nhóm: chọn 1 trong 48 biểu tượng (chia theo 6 nhóm chủ đề) và 10 màu.
- **Trợ lý AI tạo việc**: nói (giọng tiếng Việt) hoặc gõ tự nhiên, nhiều việc một lúc, ví dụ *"Giỗ ông nội 12/3 âm lịch"*, *"Mai 7 giờ sáng uống thuốc"*. Trợ lý dùng Claude (`claude-opus-5-5`, structured output). Người dùng xem lại, sửa hoặc bỏ chọn từng việc rồi mới lưu. Không có mã khóa hoặc không có mạng thì dùng bộ hiểu tiếng Việt đơn giản, chạy ngay trên máy.
- **Lặp lại**: mỗi ngày, tuần, tháng hoặc năm (dương lịch); mỗi tháng âm (Rằm, mùng Một) hoặc mỗi năm âm (ngày giỗ, không tính vào tháng nhuận). **Tùy chỉnh**: cứ N ngày/tuần/tháng/năm/tháng âm/năm âm, chọn các thứ trong tuần (ví dụ thứ 2, 4, 6). Ngày 30 âm rơi vào tháng thiếu thì chuyển sang ngày 29.
- **Chọn giờ** bằng hai bánh xe giờ/phút gọn trong một tấm kéo lên, có nút giờ nhanh; luôn vừa màn hình kể cả chữ cỡ lớn nhất.
- **Nhắc như báo thức**: chọn giờ đến từng phút; nhắc đúng giờ, trước 15 phút, 1 giờ, 1 ngày hoặc **tùy chỉnh** (N phút/giờ/ngày). Chuông kêu lặp lại đến khi tắt, hiện cả khi khóa màn hình, mở màn hình báo thức với ba nút lớn: Đã làm xong, Nhắc lại sau (5/10/15/30 phút), Tắt chuông. Mặc định kêu bằng **chuông báo thức của chính điện thoại** (trên Xiaomi là tiếng đã chọn trong ứng dụng Đồng hồ); cũng chọn được nhạc chuông hoặc âm thông báo của máy, hay ba tiếng chuông nhẹ nhàng có sẵn (Chuông gió, Đàn tranh, Chuông ngân). Nghe thử và thử chuông thật trong Cài đặt. Có thể tắt kiểu báo thức để chỉ báo một lần. Lên lịch sẵn tối đa 60 lời nhắc gần nhất trong 45 ngày tới.
- **Phong cách thiên nhiên** (nhánh `nature-style`): tranh vẽ vector, không cần ảnh. Trang Hôm nay có bầu trời đổi theo giờ (bình minh, ban ngày, hoàng hôn, đêm trăng có đom đóm). Lịch có tranh bốn mùa (mai đào, đầm sen, lá vàng và lúa chín, rừng thông). Thẻ việc có lá chìm, nhóm việc có huy hiệu hình lá, nút "đã xong" nở thành hoa, thanh tiến độ như cành non. Danh sách trống có tranh nhỏ (chậu cây, đầm sen, võng giữa hai cây), nền trang có đồi thoai thoải.
- **Giao diện thay đổi theo cài đặt**: 6 bảng màu lấy từ thiên nhiên (Hoa sen, Trà xanh, Suối mát, Nắng sớm, Đất nung, Oải hương) hoặc tự chọn màu; chế độ sáng, tối hoặc theo máy; 4 cỡ chữ; chữ đậm; tương phản cao; bo góc hoặc góc vuông; nút to rộng rãi. Mọi thay đổi áp dụng ngay, có ô xem trước.

## Riêng tư

- Dữ liệu chỉ lưu trên điện thoại (SharedPreferences).
- Mã khóa Claude API lưu trong Android Keystore (flutter_secure_storage), không nằm trong repo.
- Chỉ câu người dùng nói hoặc gõ khi bấm **Tạo việc**, kèm cách xưng hô, mới được gửi tới Anthropic. Danh sách việc và cài đặt không bao giờ được gửi đi.

## Cấu trúc mã

```
lib/
  core/       lunar.dart (âm lịch, ngày lễ), almanac.dart (xem ngày, can chi, giờ hoàng đạo),
              address.dart (xưng hô), format.dart
  models/     task.dart (lặp lại dương/âm), category.dart (nhóm biểu tượng), settings.dart
  data/       store.dart (lưu trữ, truy vấn hôm nay/quá hạn/sắp tới)
  services/   ai_service.dart (Claude), local_parser.dart (không cần AI),
              notifications.dart (báo thức), sounds.dart, speech.dart
  theme/      app_theme.dart (dựng ThemeData từ cài đặt)
  ui/         home_shell, today_page, calendar_page, categories_page,
              task_editor, pickers (giờ, lặp, nhắc), ai_sheet, settings_page,
              alarm_page, almanac_card, paper_calendar (tờ lịch), address_form, widgets
              nature/ art.dart (tranh vẽ: trời, bốn mùa, lá, đồi), decor.dart (khung tranh, nền)
sounds/       3 tiếng chuông (WAV), tạo bằng tool/make_sounds.py
test/         features_test (lặp tùy chỉnh, xem ngày, báo thức), logic_test (âm lịch, lặp lại, bộ hiểu câu), services_test (AI, kho, nhắc, giao diện),
              widget_test (luồng sử dụng chính)
```

## Phát triển

Cài Flutter **3.35.7**, Java 17 và Android SDK 36:

```sh
bash scripts/prepare.sh
flutter analyze --no-fatal-infos
flutter test
flutter run
```

`scripts/prepare.sh` tạo host Android, cấu hình package, quyền, tên app, chép tiếng chuông vào `res/raw` và tải font Be Vietnam Pro. Thư mục `android/` không được commit.

## Build tự động

Workflow `.github/workflows/android.yml`:

- **develop**: phân tích, test, build APK debug và tải lên artifact **so-viec-thu-nghiem** (14 ngày). Bản thử có package `vn.bannie.nhac_viec.dev`, cài song song với bản chính, không đụng dữ liệu thật.
- **nature-style**: như develop, artifact **so-viec-thien-nhien** (cùng package `.dev`, cài đè lên bản thử develop).
- **main**: như trên, rồi build release có chữ ký cố định, kiểm tra SHA-256 chứng chỉ và tải lên artifact **nhac-viec**. **Cần thiết lập Secrets một lần: [docs/SETUP.md](docs/SETUP.md).**

## Giới hạn

- Chỉ có Android, chưa thử trên điện thoại thật.
- Nhắc việc phụ thuộc quyền thông báo, quyền báo thức chính xác và chế độ tiết kiệm pin của từng hãng.
- Nhận giọng nói dùng dịch vụ của hệ thống và có thể cần mạng.
- Trợ lý AI cần mã khóa Claude API; phí tính theo tài khoản Anthropic của mã khóa đó.
- Chưa có sao lưu đám mây. Đừng gỡ app nếu cần giữ dữ liệu.
- Phiên bản này dùng kho dữ liệu mới, không đọc dữ liệu của bản "Nhắc việc" cũ.

## Tham khảo

- [vnlunar, BSD-3-Clause](https://pub.dev/packages/vnlunar), thuật toán âm lịch của Hồ Ngọc Đức
- [Be Vietnam Pro, OFL](https://github.com/google/fonts/tree/main/ofl/bevietnampro)
- [Claude API: structured outputs](https://platform.claude.com/docs/en/build-with-claude/structured-outputs)
- [Flutter Android signing](https://docs.flutter.dev/deployment/android)
