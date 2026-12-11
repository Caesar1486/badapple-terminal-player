# C++ 速成（本项目用到的核心）

> 目标：能读懂并编译本项目的 C++ 播放器，覆盖语法点不求全。

## 1. 编译运行
- 单文件编译：`g++ -std=c++17 -O2 main.cpp -o badapple`
- 运行：`./badapple`；安卓 Termux 下 `g++` 即 `g++ -std=c++17`。
- `-std=c++17` 指定标准；`-O2` 开启优化；无第三方库依赖，无需 `-l`。

## 2. 类型、引用、指针
- 基本类型：`int`、`char`、`unsigned char`、`uint16_t`、`uint32_t`（`<cstdint>`，定宽整数，读二进制帧头用）。
- 引用：`int& r = x;` 别名，函数内改参数用引用避免拷贝。
- 指针：`char* p` 指向内存；数组名可退化为指针。二进制读取用 `reinterpret_cast` 或逐字节读，避免未对齐访问。

## 3. STL 常用容器
- `std::string`：可变字符串，`+=`、`size()`、`c_str()`。
- `std::vector<T>`：动态数组，`push_back`、`[]`、`size()`，本项目存一帧的像素字符。
- 头文件：`<vector>` `<string>` `<fstream>` `<iostream>` `<chrono>` `<thread>` `<cstdint>` `<cstdio>`。

## 4. 文件二进制 IO
```cpp
std::ifstream fin("frames.bin", std::ios::binary);
if (!fin) { std::cerr << "打不开\n"; return 1; }
fin.read(reinterpret_cast<char*>(&w), sizeof(w));   // 读定宽整数
fin.read(buf, n);                                   // 读 n 字节到 buf
fin.good() / fin.eof() 判断读取是否完整
```
- `std::ios::binary` 关闭换行转换；文本模式在 Windows 会把 `\n` 转 `\r\n`，二进制数据必须用 binary。

## 5. 时间与延时
- `std::this_thread::sleep_for(std::chrono::milliseconds(33));` 按帧率延时。
- `std::chrono::steady_clock` 计时间隔；本项目帧间隔固定 33ms（约 30fps）。

## 6. ANSI 终端转义（动态画面关键）
- 光标归位：`\033[H`（不整屏清屏，减少闪烁）
- 清屏：`\033[2J`
- 隐藏光标：`\033[?25l`；恢复光标：`\033[?25h`
- 每帧：光标归位 → 输出该帧字符行 → 换行；下一帧覆盖。
- 手机终端（Termux）普遍支持 ANSI；不支持时画面会滚动堆叠，属终端限制。

## 7. 命令行参数
- `int main(int argc, char** argv)`：`argv[0]` 程序名，`argv[1]` 起为参数。
- 自测模式：`./badapple --dump 120` 直接打印第 120 帧并退出，便于无头测试。

## 8. 错误处理约定
- 数据文件缺失/损坏：打印原因到 `stderr`，返回非零退出码。
- 帧字节数不足：按读到的内容渲染并在日志提示，不崩溃。
- 不使用异常也能完成本项目；文件流状态位 + 返回码即可。

## 9. 与 C 的关系
C++ 兼容 C 的大部分语法；本项目用 `std::string/vector` 替代手动数组管理，用 `<fstream>` 替代 `FILE*`。原参考仓库是 C 写的，本播放器是 C++ 重写。
