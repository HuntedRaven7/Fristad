# Cập nhật

Fristad và các gói của bạn được cập nhật qua _Cập nhật > Fristad_ trong menu Fristad (`Super + Space`).


Khi có bản phát hành mới, một biểu tượng mũi tên vòng tròn sẽ xuất hiện ở phía bên phải đồng hồ của bạn. Nhấp vào đó và quá trình cập nhật sẽ bắt đầu.

![update-available](images/update-available.webp)

### Bốn kênh


Nhưng nếu bạn muốn giúp phát hiện những vấn đề tiềm ẩn đó, bạn có thể chạy trên kênh edge. Điều đó sẽ giữ cho các gói Fristad của bạn luôn theo dõi các bản dựng phát triển mới nhất, và cho phép bạn cập nhật lên các gói Arch mới nhất ngay khi chúng có sẵn. Bạn chỉ nên làm điều này nếu bạn đã có kinh nghiệm với Linux và biết cách khôi phục một hệ thống gặp sự cố.

Trước bất kỳ bản phát hành chính mới nào, chúng tôi sẽ thực hiện khâu kiểm tra cuối cùng bằng kênh RC. Nếu bạn quan tâm đến việc giúp hoàn thiện ở giai đoạn cuối, hãy ghé qua #fristad-release-candidates trên Discord.

Cuối cùng, có kênh dev, kênh này liên kết Fristad trực tiếp tới một bản checkout git của mã nguồn trong `~/fristad`, kết hợp với các gói edge. Bạn chỉ nên dùng kênh này nếu bạn là người dùng Linux có kinh nghiệm, đang làm việc trực tiếp trên Fristad và sẵn sàng chấp nhận hỏng hóc.

Bạn có thể chuyển đổi giữa các kênh bằng _Cập nhật > Kênh_ từ menu Fristad (hoặc `fristad channel set <stable|rc|edge|dev>` trong terminal, với `fristad channel current` để xem bạn đang ở đâu).

### Chuyển đổi kernel

Fristad khởi động bằng kernel `linux-fristad` của riêng nó, nhưng bạn có thể giữ các kernel khác được cài đặt bên cạnh nó, như kernel `linux` gốc của Arch hoặc một bản dựng thử nghiệm mà bạn đang kiểm tra. Khi có nhiều hơn một kernel, _Cập nhật > Kernel_ trong menu Fristad sẽ liệt kê chúng với một dấu kiểm bên cạnh kernel khởi động theo mặc định. Chọn một kernel khác, nhập mật khẩu của bạn một lần, và nó sẽ khởi động sau lần khởi động lại tiếp theo. Các kernel còn lại vẫn nằm trong menu khởi động, vì vậy bạn vẫn có thể tự tay chọn một kernel nếu kernel mặc định mới gây ra sự cố cho bạn. Trong terminal, đó là `fristad kernel` để xem kernel mặc định hiện tại, `fristad kernel list` để xem những gì đã được cài đặt, và `fristad kernel set <kernel>` để chuyển đổi.

### Cập nhật firmware

Các gói của bạn không phải là thứ duy nhất trở nên lỗi thời. Nhiều laptop và thiết bị ngoại vi cung cấp firmware BIOS, SSD và dock thông qua Linux Vendor Firmware Service, và _Cập nhật > Firmware_ trong menu Fristad sẽ tải về và cài đặt bất cứ thứ gì phần cứng của bạn đang chờ. Nó sẽ cài đặt `fwupd` trong lần đầu tiên bạn chạy nó. Rất nhiều firmware chỉ có thể được ghi trong lúc khởi động lại, vì vậy đừng ngạc nhiên khi bạn được yêu cầu khởi động lại.

Khi bạn cần thay đổi một cài đặt trong chính BIOS, hãy giữ `Alt` trong menu hệ thống (`Super + Escape`) và _Khởi động lại_ sẽ biến thành _Khởi động lại vào BIOS_, mục này sẽ khởi động lại thẳng vào phần thiết lập firmware mà không cần phải canh đúng phím khi khởi động. Từ terminal, đó là `fristad system firmware`.

### Cảnh báo về việc cập nhật trực tiếp bằng pacman/yay

Nếu bạn đã quen với Arch, bạn có thể bị cám dỗ chỉ tự mình chạy `pacman -Syu` hoặc `yay -Syu`, nhưng nếu làm vậy, bạn sẽ bỏ lỡ snapshot, các quá trình di chuyển và các bản cập nhật cấu hình mà Fristad chạy cùng với các gói mới. Đó là lý do Fristad thực sự sẽ chặn một lần nâng cấp hệ thống trực tiếp và thay vào đó hướng bạn tới `fristad update`. (Nếu bạn thực sự biết mình đang làm gì, cơ chế bảo vệ này sẽ cho bạn biết cách bỏ qua nó cho một giao dịch duy nhất.)

### Khôi phục sau một bản cập nhật lỗi

Nếu bạn từng gặp sự cố sau khi thực hiện một bản cập nhật, bạn có thể khôi phục hệ thống của mình về snapshot được chụp trước khi cập nhật. Chỉ cần khởi động lại và chọn snapshot trong menu tải khởi động từ trước khi bạn bắt đầu cập nhật.

![bootloader](images/bootloader.webp)

Nếu bằng cách nào đó các tệp cấu hình của bạn đã bị hỏng, bạn cũng có thể thực hiện cài đặt lại Fristad bằng `fristad reinstall` trong terminal. Thao tác này sẽ cài đặt lại tất cả các gói Fristad mặc định, đưa bạn về stable (edge trên Apple Silicon) và hạ cấp bất kỳ gói nào quá mới, đồng thời đặt lại tất cả các tệp cấu hình. Lưu ý rằng làm như vậy sẽ ghi đè lên tất cả các thay đổi cấu hình người dùng của bạn đối với các mặc định của Fristad!
