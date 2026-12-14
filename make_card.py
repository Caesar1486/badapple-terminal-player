#!/usr/bin/env python3
"""生成明天机房用的一页操作卡（A4 PDF）。"""
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib import colors
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (SimpleDocTemplate, Paragraph, Spacer, Table,
                                TableStyle, HRFlowable)
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_LEFT

pdfmetrics.registerFont(TTFont("CN", "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", subfontIndex=2))
pdfmetrics.registerFont(TTFont("CNB", "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", subfontIndex=2))

h1 = ParagraphStyle("h1", fontName="CNB", fontSize=21, leading=26, spaceAfter=2)
sub = ParagraphStyle("sub", fontName="CN", fontSize=9.5, leading=13, textColor=colors.HexColor("#555555"))
h2 = ParagraphStyle("h2", fontName="CNB", fontSize=13.5, leading=17, spaceBefore=11, spaceAfter=5,
                    textColor=colors.HexColor("#111111"))
body = ParagraphStyle("body", fontName="CN", fontSize=11.2, leading=17.5, alignment=TA_LEFT)
small = ParagraphStyle("small", fontName="CN", fontSize=9.6, leading=14, textColor=colors.HexColor("#333333"))
cell = ParagraphStyle("cell", fontName="CN", fontSize=10, leading=14.5)
cellb = ParagraphStyle("cellb", fontName="CNB", fontSize=10, leading=14.5)

doc = SimpleDocTemplate("/home/user/Doubao/chats/38459872431569922/badapple-cpp/机房操作卡.pdf",
                        pagesize=A4, leftMargin=17*mm, rightMargin=17*mm,
                        topMargin=14*mm, bottomMargin=12*mm,
                        title="Bad Apple 机房操作卡", author="")
S = []
S.append(Paragraph("Bad Apple 机房操作卡", h1))
S.append(Paragraph("整片 3 分 39 秒。程序只依赖 kernel32 和 winmm，机房没装运行库也能跑。", sub))
S.append(Spacer(1, 4))
S.append(HRFlowable(width="100%", thickness=0.8, color=colors.HexColor("#cccccc")))

S.append(Paragraph("出门前（今晚在宿舍做完）", h2))
S.append(Paragraph("U 盘里放一个文件夹，里面必须有这四样，缺一样都放不了：", body))
S.append(Spacer(1, 3))
rows = [[Paragraph("badapple.exe", cellb), Paragraph("程序本体，7.5 KB", cell)],
        [Paragraph("data\\", cellb), Paragraph("frames.bin 与 frames60.bin，约 47 MB", cell)],
        [Paragraph("assets\\", cellb), Paragraph("audio.pcm，约 10 MB", cell)],
        [Paragraph("说明.txt", cellb), Paragraph("可看可不看", cell)]]
t = Table(rows, colWidths=[38*mm, 120*mm])
t.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "TOP"),
                       ("TOPPADDING", (0, 0), (-1, -1), 2.5),
                       ("BOTTOMPADDING", (0, 0), (-1, -1), 2.5),
                       ("LEFTPADDING", (0, 0), (0, -1), 0)]))
S.append(t)
S.append(Spacer(1, 3))
S.append(Paragraph("整个文件夹一共约 58 MB。直接从 <b>badapple-windows-x64.zip</b> 解压出来就行，别只拖 exe 出来。", body))

S.append(Paragraph("到机房第一步：先看有没有网", h2))
S.append(Paragraph("打开浏览器访问 baidu.com。能打开走 A，打不开走 B。这一步决定后面所有操作。", body))

S.append(Paragraph("A · 机房能上网", h2))
S.append(Paragraph("1. 按 <b>Win 键</b>，输入 <b>powershell</b>，回车，弹出蓝底窗口。", body))
S.append(Paragraph("2. 在窗口里 <b>点右键</b>（就是粘贴），把老师发你的那条命令贴进去，回车。", body))
S.append(Paragraph("3. 先出现一行 <b>通道: 直连</b> 或 <b>通道: https://…</b>，然后进度条从 0% 走到 100%。", body))
S.append(Paragraph("4. 屏幕出现 <b>1) 30 fps　2) 60 fps　3) quit</b>，按 <b>1</b>，开始播放。", body))
S.append(Paragraph("命令会自己测四个通道挑最快的；卡在 0% 超过一分钟就 Ctrl+C 重来。", small))

S.append(Paragraph("B · 机房没网（或网很差）", h2))
S.append(Paragraph("1. 插 U 盘，打开那个文件夹。", body))
S.append(Paragraph("2. <b>在文件夹里双击 badapple.exe</b>，不要在外面用快捷方式，也不要先解压再双击压缩包里的。", body))
S.append(Paragraph("3. 如果弹「Windows 已保护你的电脑」：点 <b>更多信息</b>，再点 <b>仍要运行</b>。这是没有数字签名的正常提示。", body))
S.append(Paragraph("4. 菜单出现，按 <b>1</b>。", body))

S.append(Paragraph("播放过程中", h2))
rows2 = [[Paragraph("窗口太小或画面在滚", cellb), Paragraph("先按 <b>Alt+Enter</b> 全屏；还不行就右键标题栏 → 属性 → 布局，改成 80 列 × 32 行", cell)],
         [Paragraph("没有声音", cellb), Paragraph("不用管，程序照常播完", cell)],
         [Paragraph("中文变成方块", cellb), Paragraph("程序启动时已经把控制台切成 UTF-8，出现说明是旧系统，截图给我", cell)],
         [Paragraph("想停下来", cellb), Paragraph("按 <b>3</b>，或者 <b>Ctrl+C</b>", cell)]]
t2 = Table(rows2, colWidths=[40*mm, 118*mm])
t2.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "TOP"),
                        ("TOPPADDING", (0, 0), (-1, -1), 2.5),
                        ("BOTTOMPADDING", (0, 0), (-1, -1), 2.5),
                        ("LEFTPADDING", (0, 0), (0, -1), 0),
                        ("LINEBELOW", (0, 0), (-1, -2), 0.3, colors.HexColor("#e0e0e0"))]))
S.append(t2)

S.append(Paragraph("报错对照", h2))
rows3 = [[Paragraph("打不开帧数据文件", cellb), Paragraph("exe 旁边没有 data 目录。确认是在解压出来的文件夹里双击的", cell)],
         [Paragraph("窗口一闪就没了", cellb), Paragraph("双击时 cwd 不对，改从 cmd 里 cd 到文件夹再打 badapple.exe", cell)],
         [Paragraph("进度条卡住不动", cellb), Paragraph("网络断了。Ctrl+C，改用 B 方案走 U 盘", cell)]]
t3 = Table(rows3, colWidths=[40*mm, 118*mm])
t3.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "TOP"),
                        ("TOPPADDING", (0, 0), (-1, -1), 2.5),
                        ("BOTTOMPADDING", (0, 0), (-1, -1), 2.5),
                        ("LEFTPADDING", (0, 0), (0, -1), 0),
                        ("LINEBELOW", (0, 0), (-1, -2), 0.3, colors.HexColor("#e0e0e0"))]))
S.append(t3)
S.append(Spacer(1, 5))
S.append(HRFlowable(width="100%", thickness=0.6, color=colors.HexColor("#cccccc")))
S.append(Spacer(1, 3))
S.append(Paragraph("任何一步卡住，先截图，别自己改文件。程序只有 7.5 KB，出问题几乎都在路径和网络，不在程序本身。", small))

doc.build(S)
print("ok")