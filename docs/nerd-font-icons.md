# Nerd Font 图标渲染排障指南

> 适用:离线开发工具包(offline-pack)部署后,终端/编辑器里 nvim 的图标
> (lualine 状态栏、nvim-tree、telescope、blink.cmp、小企鹅 Tux 等)显示为
> **方块、问号或乱码**。

## 1. 背景:图标是怎么渲染出来的

- nvim 插件(nvim-web-devicons / lualine / telescope / blink.cmp)输出的图标是
  **Unicode 私用区(PUA)码位**,范围 `U+E000` – `U+F8FF`(如小企鹅 = `U+EBC6`)。
- 这些码位**不是标准字符**,只有 **Nerd Font** 类字体才提供字形。
- 终端渲染时:主字体缺该字形 → 走 **fallback 链**找下一个含该字形的字体 →
  都没有则显示替代符(方块/问号)。

因此出现乱码只有两类原因:
1. **系统里根本没有 Nerd Font**(→ 方块/问号);
2. **有 Nerd Font,但 fallback 链里被别的字体"劫持"**(→ 乱码,尤其被 CJK 字体劫持)。

## 2. 本项目的字体方案

`data/fonts/` 打包两套字体(可用 `tools/fetch-fonts.sh` 复现):

| 字体 | 作用 | 说明 |
|------|------|------|
| Sarasa Term SC(×10 字重) | 中文等宽 | 内置的 Nerd 图标只是极小子集(Powerline 等),**不能**当图标字体 |
| JetBrainsMono Nerd Font(×4 字重) | 完整 Nerd 图标 | 覆盖 3714 个 PUA 码位,nvim-web-devicons 的图标全部包含 |

> 注意:`fc-match "X:charset=xxxx"` 的 charset 参数**不是硬性过滤**,不能用来
> 验证"字体是否含某码位";要用 `fc-query --format '%{charset}'` 精确比对。

## 3. 根因(分终端)

### 3.1 终端是否支持"应用级 fallback 字体"

| 终端 | 支持? | 说明 |
|------|-------|------|
| **ghostty** | ⚠️ | **没有 `font-family-fallback` 配置项**(会报 `unknown field`)。fallback 自动走 fontconfig 链——所以 ghostty 也需要 99 规则,且要覆盖它的请求族 `JetBrains Mono` |
| **alacritty** | ❌ | **没有 fallback 配置项**(`[font.fallback]` 是无效键,会报 `Unused config key`)。只能靠 fontconfig 的 fallback 链 |
| foot / 其他 | 看文档 | foot 用 `font=主字体,fallback字体` 逗号列表 |

### 3.2 alacritty 乱码的深层机制(fontconfig 链)

alacritty 的 fallback 链由**无字符集条件的** `FcFontSort("monospace")` 生成,
逐字符在链中找字形。问题:

1. **用户级 charset 条件规则对 alacritty 无效**——它构建 fallback 链时请求
   不带 charset,任何 `test name="charset"` 的规则都不会触发。
2. **发行版配置在用户配置之后加载**:`/etc/fonts/conf.d/70-fonts-noto-cjk.conf`
   (及 99-language-selector-zh 等)用 match+prepend 把 Noto CJK / uming 插到
   monospace 前面 → 渲染 `U+EBC6` 时第一个含该字形的字体是 **uming/Noto CJK**
   → 渲染成乱码。
3. `mode="assign"` 只**追加**不替换(FC_DEBUG 可见),必须用 **`mode="assign_replace"`**
   才能完全替换 family 列表。

## 4. 修复步骤

### 4.1 安装字体(所有机器)

```bash
mkdir -p ~/.local/share/fonts
cp data/fonts/*.ttf ~/.local/share/fonts/
fc-cache -f
```

### 4.2 ghostty(`~/.config/ghostty/config`)

ghostty **没有** `font-family-fallback` 选项(会报 `unknown field`),
fallback 自动走 fontconfig 链——只需保持默认字体族,图标由 4.3 的系统级
99 规则提供(需覆盖 `JetBrains Mono` 族):

```ini
font-size = 12
font-family = "JetBrains Mono"     # 主字体(字母);可省略用 ghostty 默认
```

### 4.3 alacritty / ghostty + fontconfig 系统级规则(关键)

alacritty(`~/.config/alacritty/alacritty.toml`):

```toml
[font]
size = 12

[font.normal]
family = "monospace"
style = "Regular"

# bold/italic/bold_italic 同理用 "monospace"
```

安装系统级 fontconfig 规则(需要 root;`99-` 保证最后加载,压过发行版规则):

```bash
sudo cp config/fontconfig/99-offline-pack-icons.conf /etc/fonts/conf.d/
sudo fc-cache -f
```

模板内容(`config/fontconfig/99-offline-pack-icons.conf`)包含两组规则:

```xml
<!-- 终端:alacritty / foot 等(请求族 monospace) -->
<match target="pattern">
  <test name="family" compare="eq"><string>monospace</string></test>
  <edit name="family" mode="assign_replace" binding="strong">
    <string>DejaVu Sans Mono</string>          <!-- 字母:系统的默认等宽 -->
    <string>JetBrainsMono Nerd Font</string>   <!-- 图标:PUA 码位 -->
    <string>Noto Sans Mono CJK SC</string>     <!-- 中文 -->
  </edit>
</match>

<!-- ghostty(请求族 JetBrains Mono,字母保持 Noto CJK 的默认解析) -->
<match target="pattern">
  <test name="family" compare="eq"><string>JetBrains Mono</string></test>
  <edit name="family" mode="assign_replace" binding="strong">
    <string>Noto Sans Mono CJK SC</string>     <!-- 字母(ghostty 默认解析) -->
    <string>JetBrainsMono Nerd Font</string>   <!-- 图标 -->
  </edit>
</match>
```

> 若系统默认等宽不是 DejaVu Sans Mono,把第一项换成
> `fc-match monospace` 的输出结果(如 Fedora 的 `Noto Sans Mono`)。

### 4.4 foot(如使用)

```ini
[main]
font=Sarasa Term SC:size=12,JetBrainsMono Nerd Font:size=12
```

## 5. 验证方法

```bash
# 字母应命中默认等宽
fc-match "monospace"
# 图标码位应命中 JetBrainsMono
fc-match "monospace:charset=ebc6"     # 小企鹅
# fallback 链顺序:JetBrainsMono 必须排在 CJK 字体(uming 等)之前
fc-match -s "monospace" | grep -nE "JetBrainsMono|uming"
# 精确验证字体是否含某码位(不受 fc-match charset 宽松匹配影响)
fc-query --format '%{charset}' /path/to/font.ttf | tr ' ' '\n' | grep -i ebc6
```

改完配置后**重启终端**(旧进程仍用旧 fallback 链)。

## 6. 常见坑速查

| 坑 | 现象 | 解法 |
|----|------|------|
| 装了 Sarasa 但图标仍方块 | Sarasa 内置 Nerd 图标是**子集**,无 devicons 码位 | 必须另装完整 Nerd Font(JetBrainsMono Nerd Font 等) |
| `fc-match "X:charset=ebc6"` 命中就以为字体含该码位 | 误判 | 用 `fc-query` 精确验证 |
| 用户级 fonts.conf 的 charset 规则对 alacritty 无效 | 规则"生效"(fc-match 带 charset 时)但终端仍乱码 | alacritty 的 fallback 链无 charset 条件;改用系统级 99 规则 |
| `mode="assign"` 没效果 | family 列表仍是系统那一大串 | 用 `mode="assign_replace"` 完全替换 |
| 99 规则"不生效" | 链里 JetBrainsMono 仍在 CJK 后 | 确认 root 安装到 `/etc/fonts/conf.d/` 且 `fc-cache -f`;`fc-conflist` 检查加载 |
| alacritty 报 `Unused config key: fallback` | 配置警告 | alacritty 无 fallback 键,删除 `[font.fallback]`,靠 fontconfig |
| ghostty 报 `font-family-fallback: unknown field` | 启动报错 | ghostty 无该选项,删除此行;fallback 自动走 fontconfig,99 规则需覆盖 ghostty 的请求族 `JetBrains Mono` |

## 7. 相关文件

- `data/fonts/` — 打包字体(Sarasa Term SC + JetBrainsMono Nerd Font)
- `tools/fetch-fonts.sh` — 字体下载脚本
- `config/fontconfig/99-offline-pack-icons.conf` — alacritty/系统级 fallback 规则模板
- `tools/gen-pua-fallback.sh` — 生成"逐码位 charset 规则"的工具(对按字符请求
  fontconfig 的应用有效;对 alacritty 无效,alacritty 请用 99 规则)
- `neovide-config.toml` — neovide 组合字体配置
