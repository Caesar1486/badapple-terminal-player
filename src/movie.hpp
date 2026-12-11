// movie.hpp — 帧数据结构与加载校验（零依赖，header-only）
#pragma once
#include <cstdint>
#include <fstream>
#include <ios>
#include <stdexcept>
#include <string>
#include <vector>

namespace ba {

struct Movie {
    uint16_t width = 0;
    uint16_t height = 0;
    uint32_t frames = 0;
    uint16_t version = 0;
    std::vector<std::vector<uint8_t>> packed;  // 每帧原始字节（v2: 256 色索引流）
};

namespace detail {

inline uint16_t le16(const uint8_t* p) {
    return static_cast<uint16_t>(p[0]) | static_cast<uint16_t>(p[1] << 8);
}
inline uint32_t le32(const uint8_t* p) {
    return static_cast<uint32_t>(p[0])        |
           static_cast<uint32_t>(p[1] << 8)  |
           static_cast<uint32_t>(p[2] << 16) |
           static_cast<uint32_t>(p[3] << 24);
}

inline void read_or_throw(std::ifstream& f, void* dst, std::streamsize n,
                          const std::string& what) {
    f.read(static_cast<char*>(dst), n);
    if (f.gcount() != n) throw std::runtime_error("读取失败: " + what);
}

}  // namespace detail

// 加载并校验帧数据；任何不完整/损坏都抛 runtime_error
inline Movie load_movie(const std::string& path) {
    std::ifstream fin(path, std::ios::binary);
    if (!fin) throw std::runtime_error("无法打开数据文件: " + path);

    char magic[4];
    detail::read_or_throw(fin, magic, 4, "魔数");
    if (std::string(magic, 4) != "BADP")
        throw std::runtime_error("帧数据格式错误（魔数不符）");

    uint8_t hdr[10];
    detail::read_or_throw(fin, hdr, sizeof(hdr), "帧头");
    const uint16_t version = detail::le16(hdr);
    const uint16_t width   = detail::le16(hdr + 2);
    const uint16_t height  = detail::le16(hdr + 4);
    const uint32_t count   = detail::le32(hdr + 6);

    if (version != 2)
        throw std::runtime_error("不支持的数据版本: " + std::to_string(version) +
                                 "（请使用新版 tools/ 重新生成 v2 帧数据）");
    if (width == 0 || height == 0 || count == 0)
        throw std::runtime_error("帧头字段非法");

    Movie m;
    m.width = width;
    m.height = height;
    m.frames = count;
    m.version = version;

    const size_t bpf = static_cast<size_t>(width) * height;  // v2: 1 byte/像素
    m.packed.reserve(count);
    for (uint32_t i = 0; i < count; ++i) {
        std::vector<uint8_t> buf(bpf);
        detail::read_or_throw(fin, buf.data(), bpf,
                              "第 " + std::to_string(i + 1) + " 帧");
        m.packed.push_back(std::move(buf));
    }
    return m;
}

}  // namespace ba
