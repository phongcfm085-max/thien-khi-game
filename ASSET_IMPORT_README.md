# Thiên Khí — Asset Import Batch 01

Five original uploaded image sheets, renamed for use by Codex in Godot 4.

These are ORIGINAL UNSLICED sheets. Do not assume a regular sprite grid, transparent background, or valid animation timing without inspection.

## Codex instructions
1. Inspect each image, verify alpha and distinguish real transparency from black backgrounds.
2. Identify sprites and regions; crop without damaging pixels, preserving source files.
3. Create an asset manifest with frame regions, pivot points, and intended UI/VFX usage.
4. Integrate into Godot 4 on a separate branch; do not overwrite existing scenes.
5. Run import checks and report any untested behavior.

## Tài nguyên Godot

Năm ảnh nguồn trong `assets/imported/` có kênh alpha. Chúng được giữ nguyên.
`assets/sliced/regions.json` ghi 92 vùng đã tách, với tọa độ biên theo pixel
trên ảnh gốc, kích thước đích và tâm vẽ chuẩn hóa. Có thể chạy lại
`python3 tools/slice_imported.py` với Pillow.

| Sheet | Nội dung đã tách |
| --- | --- |
| Combat | Vòng phép, va chạm, từng chữ số, dấu cộng/trừ và nhãn chiến đấu |
| Megumin | Bốn biểu cảm dùng theo trạng thái nhân vật |
| Đạo cụ | Sáu khung cổng, bốn khung bia đá và các biển, bảng chỉ đường |
| Vật phẩm | Bình, tiền, chìa, rương, tám dáng mèo và bảng kết quả |
| HUD | Khung, thanh chỉ số, nền thanh và biểu tượng phép |

`scenes/imported_animation.tscn` có ba chế độ cổng, vòng phép và va chạm.
Trong trận, Mưa Thiên Thạch dùng vòng phép đã tách để báo vị trí, sau đó dùng
các khung rơi và nổ từ ảnh tham chiếu đã cung cấp. Cầu tích lực dùng các khung
cầu xanh từ ảnh tham chiếu. Bản đồ dùng hình nền gốc cùng lớp đất lộ ra dưới
chín cụm cảnh vật. Dùng `tools/prepare_forest_patches.py` với Pillow và NumPy
để tái tạo lớp này. Các cụm ngoài những vùng đã chọn vẫn nằm trong nền tĩnh.
