# Hồng Liên · Rừng Cổ Ngữ

Bản chơi thử Song Hỏa 0.4.0 của game hành động 2D, làm bằng Godot 4.8 và GDScript. Game có một màn rừng, giao diện tiếng Việt, điều khiển cảm ứng ngang và bàn phím. Game chạy ngoại tuyến.

## Chơi thử

Chạm chân dung góc dưới bên phải để chọn Megumin hoặc Ace rồi bấm **Vào rừng**. Trong trận, chạm **ĐỔI** cạnh thanh máu hoặc nhấn **C / Tab**. Hai nhân vật dùng chung HP, MP và vị trí, có hồi chiêu riêng. Đổi tướng khi đang tụ lực sẽ hủy tụ miễn phí. Đòn đã phóng, mưa thiên thạch và vùng cháy tiếp tục hoạt động.

Hạ ba slime ở lối mòn phía tây và hai quái cầm chùy ở khu phế tích. Cổng đá sẽ gọi Hộ vệ thạch anh. Đánh bại nó rồi đến gần Lõi thạch anh để hoàn thành màn.

Chạm ô nhiệm vụ ở góc trên bên phải để mở bản đồ. Nhân vật là chấm xanh. Đi men theo bờ phía bắc của hồ để tìm ngôi đền và chiếc rương gần nhau. Rương tăng 25% sát thương đến hết lượt. Đền hồi đầy máu và mana sau mỗi 18 giây. Bình rơi từ quái sẽ bay tới khi người chơi đến gần.

### Ace

Kéo nhẹ cần để đi bộ, kéo xa để chạy. Giữ đánh thường để nối ba cú đấm. Đòn trúng tích tối đa 3 tầng cháy trong 2,64 giây và gây sát thương mỗi nửa giây. Khi nhiệt đạt 100%, Lam hỏa tăng 25% sát thương đòn của Ace trong 6 giây. Dùng Phượng giáng sau khi đã tích đủ ba tầng để tăng sát thương lúc tiếp đất.

| Cảm ứng | Phím | Tác dụng | MP |
| --- | --- | --- | ---: |
| Đánh thường | J | Giữ và kéo theo hướng muốn đấm. Mỗi lần trúng hồi 3 MP | 0 |
| Skill 1 · Hỏa quyền | 1 hoặc F | Giữ 1,4 giây để tụ đầy, thả theo dải đỏ. Đủ lực sẽ đốt mặt đất | 22 |
| Skill 2 · Hỏa tốc | 2 hoặc Space | Lướt xuyên qua địch, để lại một vệt lửa | 0 |
| Skill 3 · Lốc xích viêm | 3 hoặc I | Đá xoay ba nhịp, có thể di chuyển | 14 |
| Skill 4 · Tam điểu | 4 hoặc K | Gọi ba chim lửa biết tìm mục tiêu mới sau khi hạ địch | 18 |
| Skill 5 · Phản hỏa | 5 hoặc Q | Chặn một đòn trong 1,32 giây. Phản công thành công sẽ hoàn 12 MP | 12 |
| Skill 6 · Đại nhật | 6 hoặc L | Giữ 1,95 giây để tụ đầy, kéo chọn tâm, thả để mặt trời rơi sau 0,72 giây | 45 |
| Skill 7 · Phượng giáng | 7 hoặc U | Nhảy tới vòng đỏ, gây thêm 16 sát thương mỗi tầng cháy rồi đốt vùng đáp | 36 |

Có thể tiếp tục giữ Skill 1 và 6 khi đã đầy. MP và thời gian hồi chỉ tính khi ra đòn. Trong lúc phải đợi kết thúc một động tác khác, chân dung đổi tướng sẽ tối đi.

### Megumin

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
| scripts/ace.gd | Chuyển tướng, bộ chiêu của Ace, nhiệt, thiêu đốt và phản đòn |
| scripts/ace_art.gd | Tư thế, hoạt ảnh, vòng cảnh báo, đạn và hiệu ứng của Ace |
| scripts/art.gd | Tọa độ chân, đầu gậy, nhịp bước và điểm rơi trong từng khung hình |
| scripts/view.gd | Camera, thứ tự lớp, hoạt ảnh, ánh sáng, mưa, hiệu ứng phép |
| scripts/audio.gd | Nhạc nền và âm thanh tổng hợp của đòn đánh, né, nhặt đồ |
| assets/regions.json | Tọa độ vùng ảnh giao diện và đạo cụ trong interface.png |

Nền rừng dùng tranh gốc tỉ lệ 2 pixel ảnh cho mỗi đơn vị thế giới. Vùng va chạm bám theo địa hình vẽ sẵn của bản đồ 1344 × 756. Bản phác thảo 40 × 22 ô là mốc bố cục. Tọa độ đã được căn theo hình cột đá, mặt nước và cầu thang thật.

### Chuyển động và hiệu ứng

Ace có 14 bảng tư thế gồm 224 ô, 4 bảng hiệu ứng gồm 64 ô, 9 biểu tượng và một tranh bìa. Mỗi chu kỳ dùng 8 khung. Khung bên trái được lật từ bên phải. Đi bộ, chạy và vừa chạy vừa đánh chọn khung theo quãng đường. Đứng yên, bị đánh, ngã, tụ lực và các chiêu tính theo thời gian. Các tệp bắt đầu bằng `ace_` được tạo riêng cho nhân vật này.

Megumin dùng 84 khung của bản Hỏa Vũ. Khi thay ảnh, giữ bố cục bốn cột và tỉ lệ nhập ảnh 1/2 trong Godot. Tọa độ trong `scripts/art.gd` tính theo pixel ảnh gốc. Các hình quay sang trái dùng lại khung nhìn ngang đã lật.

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
godot --headless --fixed-fps 30 --path . --script res://tests/ace.gd
godot --headless --fixed-fps 30 --path . --script res://tests/ace_showcase.gd
```

Hai bộ đầu kiểm tra 62 tình huống chiến đấu và 26 thao tác cảm ứng, bàn phím. Bộ art.gd kiểm tra 84 ô ảnh, các điểm neo và 36 tình huống thả Skill 1 ở bốn hướng. Các lượt playthrough và showcase chơi hết màn. Bộ ace.gd kiểm tra 185 tình huống về hoạt ảnh, cảm ứng, đổi tướng và chiến đấu. Lượt ace_showcase yêu cầu thắng trận, dùng đánh thường và đủ bảy kỹ năng, đổi tướng hai lần, phản đòn và tụ đầy cả hai chiêu.

Hai lệnh sau dùng chế độ đồ họa để quay lại một trận và xuất 480 PNG trong suốt. Mỗi thư mục trong gói ảnh chứa 8 khung 224 × 224. Điểm đặt chân là (112, 184). Chọn tên ZIP mới cho mỗi lần xuất.

```sh
godot --path . --fixed-fps 60 --write-movie ../showcase.avi --script res://tests/ace_showcase.gd
godot --path . --script res://tests/ace_frames.gd -- "$PWD/../Ace_PNG_8_Frame.zip"
```

Bản xuất loại bỏ thư mục kiểm thử và tranh tham khảo. Gói thử **Hồng Liên • Song Hỏa** dùng mã `org.jat.honglien.songhoa` để cài song song với các bản trước. Mỗi ứng dụng lưu kỷ lục riêng. Khi xuất lại gói thử, đổi mã gói và tên ứng dụng trong bản sao của cấu hình Android trước khi ký.

## Tư liệu

Nhân vật Megumin và phần lớn đồ họa dựa trên các hình đã cung cấp cho dự án. Phần bổ sung gồm cảnh bìa, hoạt ảnh chạy về phía bắc, rương, đền, hai bình hồi phục và Lõi thạch anh. Nhạc nền grove.ogg được tạo riêng cho màn này. Giấy phép của Godot, Inter và Lora nằm trong assets. Bộ mã nguồn dành cho bản thử riêng tư, không kèm quyền phát hành nhân vật hay tác phẩm của bên thứ ba.
