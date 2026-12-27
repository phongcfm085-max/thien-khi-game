# Hồng Liên · Rừng Cổ Ngữ

Bản chơi thử 0.1.1 của game hành động 2D, làm bằng Godot 4.8 và GDScript. Game có một màn rừng, giao diện tiếng Việt, điều khiển cảm ứng ngang và bàn phím. Game chạy ngoại tuyến.

## Chơi thử

Chọn **Vào rừng**. Hạ ba slime ở lối mòn phía tây và hai quái cầm chùy ở khu phế tích. Cổng đá sẽ gọi Hộ vệ thạch anh. Đánh bại nó rồi đến gần Lõi thạch anh để hoàn thành màn.

Chạm ô nhiệm vụ ở góc trên bên phải để mở bản đồ. Nhân vật là chấm xanh. Đi men theo bờ phía bắc của hồ để tìm ngôi đền và chiếc rương gần nhau. Rương tăng 25% sát thương đến hết lượt. Đền hồi đầy máu và mana sau mỗi 18 giây. Bình rơi từ quái sẽ bay tới khi người chơi đến gần.

| Cảm ứng | Phím | Tác dụng |
| --- | --- | --- |
| Kéo bên trái | WASD hoặc phím mũi tên | Đi chậm hoặc chạy theo hướng kéo |
| Giữ nút gậy phép | J | Tự bắn liên tục mục tiêu gần nhất. Tốn 4 mana và hồi 4 mana khi trúng |
| Skill 1 · Bắn dải | F | Kéo để ngắm và giữ để bắn liên tục. Dải đỏ báo vùng trúng đòn, tốn 8 mana mỗi loạt |
| Quả cầu lửa | K | Tốn 24 mana. Đánh lan quanh điểm chạm |
| Khiên ma pháp | Q | Hấp thụ tối đa 95 sát thương trong 4,8 giây, tốn 20 mana |
| Chiếc ủng | Space | Chạm để lướt theo hướng đang nhìn; kéo nút tới điểm muốn lướt trên điện thoại |
| Mưa thiên thạch | I | Kéo để ngắm, giữ tối đa 3 giây để mở rộng vùng rơi, rồi thả để gọi ba đợt thiên thạch. Tốn 40 mana |
| Explosion | L | Kéo để ngắm, giữ tối đa 3 giây để tăng bán kính và sát thương, rồi thả để tạo một vụ nổ với sóng xung kích. Tốn 72 mana |
| Cầu lửa tích lực | U | Kéo để ngắm, giữ tối đa 3 giây để tăng kích thước và sát thương. Tốn 24 mana |
| Bàn tay | E | Mở rương hoặc hồi phục ở đền |
| Ô nhiệm vụ | M | Xem bản đồ hoặc trở về |
| Nút tạm dừng | P hoặc Esc | Tạm dừng, chỉnh âm thanh, rung màn hình hoặc mưa giông |

Vòng đỏ cho biết vùng sắp trúng đòn. Đợi khi viền vàng gần khép kín rồi lướt ra ngoài. Hộ vệ đổi đòn khi còn nửa máu. Kéo Explosion ra xa tâm quái để tấn công ngoài tầm với; dùng Khiên khi không kịp né.

Trong **Tạm dừng → Kỹ năng**, chạm hai ô để đổi chỗ các nút cảm ứng. Phím bàn phím giữ theo từng phép. Bình nhặt khi HP hoặc MP đã đầy được cất vào **Túi đồ** để dùng sau.

Sóng xung kích của Explosion dọn một số cụm cây, bụi và đá đã được tách khỏi nền. Cảnh vật bắt đầu mọc lại sau khoảng 74 giây và phục hồi sau 90 giây.

Cài đặt, cách xếp nút và kỷ lục được lưu cục bộ trong user://records.cfg. Trở về màn hình chính sẽ kết thúc lượt hiện tại.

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
| scripts/view.gd | Camera, thứ tự lớp, hoạt ảnh, ánh sáng, mưa, hiệu ứng phép |
| scripts/audio.gd | Nhạc nền và âm thanh tổng hợp của đòn đánh, né, nhặt đồ |
| assets/regions.json | Tọa độ vùng ảnh giao diện và đạo cụ trong interface.png |

Nền rừng dùng tranh gốc tỉ lệ 2 pixel ảnh cho mỗi đơn vị thế giới. Vùng va chạm bám theo địa hình vẽ sẵn của bản đồ 1344 × 756. Bản phác thảo 40 × 22 ô là mốc bố cục. Tọa độ đã được căn theo hình cột đá, mặt nước và cầu thang thật.

Các ảnh dùng trong game đã được đóng thành bộ sprite. Trong mage.png, hàng 0–3 là tư thế chờ, hàng 4 là chạy ngang và được lật khi đổi hướng, 5–8 là bắn, 9–12 là tung phép, 13–16 là trúng đòn, 17–20 là ngã và 21–24 là hồi phục. Chạy về trước dùng hàng đầu của beasts.png, chạy về sau dùng bốn khung mới trong north.png. Phần lớn hiệu ứng phép nằm trong magic.png. Thứ tự hướng được chọn theo nội dung ảnh.

## Kiểm thử

Từ thư mục chứa project.godot, chạy lần lượt với Godot 4.8 trên máy phát triển.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/checks.gd
godot --headless --path . --script res://tests/touch.gd
godot --headless --path . --script res://tests/playthrough.gd
```

Hai bộ đầu kiểm tra gameplay và thao tác cảm ứng mô phỏng. Bộ cuối chơi trọn màn bằng lệnh di chuyển và kỹ năng. Chạy cảnh tests/replay.tscn để xem lại lộ trình, hoặc dùng Movie Maker ở 30 FPS để quay. Các tệp kiểm thử được loại khỏi bản xuất.

## Tư liệu

Nhân vật Megumin và phần lớn đồ họa dựa trên các hình đã cung cấp cho dự án. Phần bổ sung gồm cảnh bìa, hoạt ảnh chạy về phía bắc, rương, đền, hai bình hồi phục và Lõi thạch anh. Nhạc nền grove.ogg được tạo riêng cho màn này. Giấy phép của Godot, Inter và Lora nằm trong assets. Bộ mã nguồn dành cho bản thử riêng tư, không kèm quyền phát hành nhân vật hay tác phẩm của bên thứ ba.
