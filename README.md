# Hồng Liên · Rừng Cổ Ngữ

Bản chơi thử 0.3.0 của game hành động 2D, làm bằng Godot 4.8 và GDScript. Game có một màn rừng, giao diện tiếng Việt, điều khiển cảm ứng ngang và bàn phím. Game chạy ngoại tuyến.

## Chơi thử

Chọn **Vào rừng**. Hạ ba slime ở lối mòn phía tây và hai quái cầm chùy ở khu phế tích. Cổng đá sẽ gọi Hộ vệ thạch anh. Đánh bại nó rồi đến gần Lõi thạch anh để hoàn thành màn.

Chạm ô nhiệm vụ ở góc trên bên phải để mở bản đồ. Nhân vật là chấm xanh. Đi men theo bờ phía bắc của hồ để tìm ngôi đền và chiếc rương gần nhau. Rương tăng 25% sát thương đến hết lượt. Đền hồi đầy máu và mana sau mỗi 18 giây. Bình rơi từ quái sẽ bay tới khi người chơi đến gần.

| Cảm ứng | Phím | Tác dụng |
| --- | --- | --- |
| Kéo bên trái | WASD hoặc phím mũi tên | Đi chậm hoặc chạy theo hướng kéo |
| Đánh thường | J | Giữ để bắn liên tục. Kéo để ngắm theo dải đỏ. Trúng đích hồi 4 mana |
| Skill 1 · Tụ lửa | 1 hoặc F | Giữ tối đa 1,15 giây để đạt toàn lực, kéo để ngắm, thả để bắn. Có thể giữ tiếp khi đã đầy. Tốn 32 mana |
| Skill 2 · Lướt | 2 hoặc Space | Chạm để lướt theo hướng nhìn hoặc kéo đến điểm muốn tới. Hủy tụ lửa khi chưa bắn và hoàn mana |
| Skill 3 · Hỏa liên | 3 hoặc I | Những vụ nổ xòe hình quạt phía trước. Tốn 14 mana |
| Skill 4 · Cầu lửa | 4 hoặc K | Bắn nhanh một quả cầu bám mục tiêu và nổ lan. Tốn 24 mana |
| Skill 5 · Khiên | 5 hoặc Q | Hấp thụ tối đa 95 sát thương trong 4,8 giây. Tốn 20 mana |
| Skill 6 · Explosion | 6 hoặc L | Kéo chọn tâm nổ hoặc chạm để tự ngắm. Một vụ nổ lớn, sau đó pháp sư kiệt sức. Tốn 72 mana |
| Skill 7 · Mưa thiên thạch | 7 hoặc U | Kéo chọn vùng mưa hoặc chạm để tự ngắm. 24 viên rơi thành 8 đợt. Tốn 50 mana |
| Bàn tay | E | Mở rương hoặc hồi phục ở đền |
| Ô nhiệm vụ | M | Xem bản đồ hoặc trở về |
| Nút tạm dừng | P hoặc Esc | Tạm dừng, chỉnh âm thanh, rung màn hình hoặc mưa giông |

Mỗi vòng đỏ cam của mưa thiên thạch báo trước một điểm rơi trong 0,79 giây. Từng viên gây sát thương khi chạm đất. Sau khi triệu hồi, bạn có thể vừa chạy vừa đánh trong lúc các đợt tiếp theo rơi xuống. Explosion và mưa thiên thạch hồi riêng trong 11 và 9 giây. Cả hai dùng chung thanh mana.

Vòng đỏ của quái cho biết vùng sắp trúng đòn. Đợi khi viền vàng gần khép kín rồi lướt ra ngoài. Hộ vệ đổi đòn khi còn nửa máu.

Cài đặt và kỷ lục được lưu cục bộ trong user://records.cfg. Trở về màn hình chính sẽ kết thúc lượt hiện tại.

## Mở dự án

1. Giải nén thư mục. Dùng Godot 4.8 Standard để nhập project.godot.
2. Đợi Godot nhập ảnh, font và âm thanh. Chạy main.tscn bằng F5.
3. Cấu hình xuất Android và Web có sẵn trong export_presets.cfg. Bản thử trên Android dùng kiến trúc ARM64 và gói org.jat.honglien. Bản Web dùng WebGL 2, một luồng.

Nếu tự xuất APK, hãy dùng khóa riêng của bạn để ký trước khi cài. Khóa dùng cho bản thử được giữ bên ngoài dự án. Android yêu cầu cùng chữ ký khi cài đè. Gỡ bản cũ sẽ xóa kỷ lục và tùy chọn đã lưu.

## Mã nguồn

| Tệp | Phần có thể thay đổi |
| --- | --- |
| scripts/main.gd | Điều khiển nhiều ngón, menu, bản đồ, giao diện, lưu kỷ lục |
| scripts/battle.gd | Tốc độ di chuyển, mana, hồi chiêu, sát thương, quái, boss, điều kiện thắng thua |
| scripts/forest.gd | Va chạm, cầu thang, bờ hồ, đường đi A*, vị trí quái và vật thể |
| scripts/art.gd | Tọa độ chân, đầu gậy, nhịp bước và điểm rơi trong từng khung hình |
| scripts/view.gd | Camera, thứ tự lớp, hoạt ảnh, ánh sáng, mưa, hiệu ứng phép |
| scripts/audio.gd | Nhạc nền và âm thanh tổng hợp của đòn đánh, né, nhặt đồ |
| assets/regions.json | Tọa độ vùng ảnh giao diện và đạo cụ trong interface.png |

Nền rừng dùng tranh gốc tỉ lệ 2 pixel ảnh cho mỗi đơn vị thế giới. Vùng va chạm bám theo địa hình vẽ sẵn của bản đồ 1344 × 756. Bản phác thảo 40 × 22 ô là mốc bố cục. Tọa độ đã được căn theo hình cột đá, mặt nước và cầu thang thật.

### Chuyển động và hiệu ứng

Bản Hỏa Vũ có 84 khung hình mới. Khi thay ảnh, giữ bố cục bốn cột và tỉ lệ nhập ảnh 1/2 trong Godot. Tọa độ trong `scripts/art.gd` tính theo pixel ảnh gốc. Các hình quay sang trái dùng lại khung nhìn ngang đã lật.

| Bộ ảnh | Khung | Nội dung |
| --- | ---: | --- |
| rest.png | 12 | Nhịp thở, chống tay, chớp mắt và chỉnh mũ |
| stride.png | 12 | Bước chạy ngang, về phía trước và phía sau |
| firing.png | 12 | Chạy khi ngắm, bắn và tụ lửa |
| spell_poses.png | 16 | Giơ gậy, tụ lực, phóng phép, lướt và đập gậy |
| recover.png | 16 | Trúng đòn, kiệt sức và đứng dậy |
| flames.png | 16 | Đuôi thiên thạch, va đất, cầu lửa xoáy và lửa trồi lên |

Nhịp chân thay đổi theo quãng đường di chuyển và đảo chiều khi vừa ngắm vừa lùi. Đạn rời đầu gậy rồi hòa vào quỹ đạo va chạm trong 0,115 giây. Vị trí viên đá lúc chạm đất trùng với tâm vòng báo đỏ. Các ảnh cũ `mage.png`, `hero_movement.png` và `north.png` vẫn nằm trong dự án để đối chiếu và được loại khỏi gói xuất.

## Kiểm thử

Từ thư mục chứa project.godot, chạy lần lượt với Godot 4.8 trên máy phát triển.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/checks.gd
godot --headless --path . --script res://tests/touch.gd
godot --headless --path . --script res://tests/art.gd
godot --headless --path . --script res://tests/playthrough.gd
godot --headless --fixed-fps 30 --path . --script res://tests/showcase.gd
```

Hai bộ đầu kiểm tra 62 tình huống chiến đấu và 26 thao tác cảm ứng, bàn phím. Bộ art.gd kiểm tra 84 ô ảnh, các điểm neo và 36 tình huống thả Skill 1 ở bốn hướng. Hai bộ cuối chơi hết màn. Lượt showcase yêu cầu đánh thường và đủ bảy kỹ năng. Để quay lại lượt này, chạy lệnh sau từ thư mục dự án.

```sh
godot --path . --fixed-fps 30 --write-movie ../showcase.avi --script res://tests/showcase.gd
```

Bản xuất loại bỏ thư mục kiểm thử và tranh tham khảo. Gói thử **Hồng Liên • Hỏa Vũ** dùng mã `org.jat.honglien.hoavu` để cài song song với bản chính và Mưa Lửa. Mỗi ứng dụng lưu kỷ lục riêng. Khi xuất lại gói thử, đổi mã gói và tên ứng dụng trong bản sao của cấu hình Android trước khi ký.

## Tư liệu

Nhân vật Megumin và phần lớn đồ họa dựa trên các hình đã cung cấp cho dự án. Phần bổ sung gồm cảnh bìa, hoạt ảnh chạy về phía bắc, rương, đền, hai bình hồi phục và Lõi thạch anh. Nhạc nền grove.ogg được tạo riêng cho màn này. Giấy phép của Godot, Inter và Lora nằm trong assets. Bộ mã nguồn dành cho bản thử riêng tư, không kèm quyền phát hành nhân vật hay tác phẩm của bên thứ ba.
