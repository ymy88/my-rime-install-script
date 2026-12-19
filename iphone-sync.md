# 手机同步说明（Mac → iPhone 仓输入法）

把 Mac 上 `~/Library/Rime` 里的雾凇拼音配置和用户词库推到 iPhone 的「仓输入法」（Hamster）。
方向是单向的：Mac → 手机。两边词库不会自动同步，各自积累。

设备与路径（实测）：

| 项 | 值 |
|---|---|
| 仓输入法 bundle id | `dev.fuxiao.app.Hamster` |
| 手机上「应用文件 → Rime」 | 沙盒内的 `Documents/Rime`，AFC 远程路径写 `/Documents/Rime` |
| 手机上「键盘文件」 | App Group 容器里的 `InputSchema/Rime`，AFC 访问不到 |
| 手机用户词库平时所在位置 | 键盘容器（打字时由键盘扩展写入），不在 `Documents` 里 |

## 0. 前提条件

1. iPhone 已装仓输入法，USB 连上 Mac、保持解锁；首次连接要在手机上点「信任此电脑」。
2. iPhone「设置 → 通用 → 键盘 → 键盘 → 仓输入法 → **允许完全访问**」必须打开。
   不开这个开关，键盘扩展对词库目录只有读权限，用户词库不会落盘（官方文档：「默认情况，键盘对「键盘文件」目录只能读，不能写，所以键盘生成的自造词文件是无法保存的」）。
3. 仓输入法 App →「RIME」→「**部署时覆盖键盘词库文件**」保持**关闭**（部署前临时打开，见第 4 节）。
4. Mac 上装依赖（本仓库的 uv 项目提供 `pymobiledevice3`）：

   ```sh
   cd ~/Projects/my-rime-install-script
   uv sync
   ```

5. 确认能看到手机：

   ```sh
   cd ~/Projects/my-rime-install-script
   uv run python -m pymobiledevice3 usbmux list
   ```

## 1. 打包（在 Mac 上生成手机用的 Rime 目录）

```sh
cd ~/Projects/my-rime-install-script
D=$(date +%Y%m%d)
PKG=iphone-$D/Rime
mkdir -p "$PKG"

# 1.1 复制 Mac 的 Rime 目录，排除手机端自己会生成或自己拥有的文件
rsync -a \
  --exclude build --exclude user.yaml --exclude installation.yaml \
  --exclude rime_ice.custom.yaml --exclude squirrel.custom.yaml \
  --exclude '.DS_Store' --exclude '*.bak' \
  ~/Library/Rime/ "$PKG"/

# 1.2 手机只留小鹤双拼
#     手工编辑 $PKG/default.custom.yaml，把 schema_list 里的
#       - schema: rime_ice
#     这一行删掉（其余补丁：半角符号、Shift 切换、逗号句号翻页都保留）

# 1.3 带上 Mac 的用户词库（放最后，保证是最新的）
rsync -a --delete ~/Library/Rime/rime_ice.userdb/ "$PKG/rime_ice.userdb/"

# 1.4 打成压缩包（手工传输时用；AFC 推送不需要）
(cd "iphone-$D" && zip -r -q "Rime-$D.zip" Rime)
```

打包里**必须有** `rime_ice.userdb/`；**必须没有** `build/`、`user.yaml`、`installation.yaml`（后两份是手机自己的，推过去会覆盖手机的 `installation_id` 和构建时间）。

排除项说明：

- `rime_ice.custom.yaml`：全拼方案 `rime_ice` 的模糊音补丁，手机只用小鹤双拼，不需要
- `squirrel.custom.yaml`：macOS 鼠须管的皮肤，iOS 上无用
- `build/`：编译产物，手机重新部署时会自己重建

## 2. 先备份手机上现有配置

```sh
cd ~/Projects/my-rime-install-script
uv run python -m pymobiledevice3 apps pull dev.fuxiao.app.Hamster \
  /Documents/Rime "./phone-backup-$(date +%Y%m%d)" --documents
```

两个已知行为：

- 远程路径**必须写绝对路径** `/Documents/Rime`；写成相对名 `Rime` 会报 `AfcFileNotFoundError: ... OBJECT_NOT_FOUND`（「相对 Documents」只在交互式 `apps afc` shell 里成立）
- pull 一个目录时会在本地目标下再建一层同名目录，实际结果是 `phone-backup-20261220/Rime/...`

## 3. 推送到手机

```sh
cd ~/Projects/my-rime-install-script
D=$(date +%Y%m%d)
SRC="iphone-$D/Rime"
push() { uv run python -m pymobiledevice3 apps push dev.fuxiao.app.Hamster "$1" "$2" --documents; }

# 3.1 顶层文件（*.yaml / *.txt，逐个别漏）
for f in $(cd "$SRC" && ls -p | grep -v /); do
  push "$SRC/$f" "/Documents/Rime/$f"
done

# 3.2 目录：远程写 /Documents/Rime（AFC 会把本地目录名拼到远程路径后面）
for d in cn_dicts en_dicts lua opencc rime_ice.userdb; do
  push "$SRC/$d" "/Documents/Rime"
done
```

坑：推目录时把远程写成 `/Documents/Rime/lua`，手机上会变成 `Rime/lua/lua`（多嵌套一层）。

不要推 `user.yaml`、`installation.yaml`、`build/`。

## 4. 在手机上部署（顺序不能错）

1. 打开仓输入法 →「RIME」→ 把「**部署时覆盖键盘词库文件**」**打开**
2. 点「**重新部署**」，等部署结束（第一次编译新词库要十几秒）
3. 把「部署时覆盖键盘词库文件」**关回去**

为什么必须这样：仓输入法源码 `Packages/HamsterKeyboardKit/Sources/RimeContext/RimeContext.swift` 的 `deployment` 函数，在 `overrideDictFiles == false` 时先执行

```swift
try FileManager.copyAppGroupUserDict(regex)   // 键盘容器里的 userdb → 应用文件
```

手机上打的字存在键盘容器，「应用文件」里是刚推过去的 Mac 词库。开关关着的话，这一步会先用手机里那份小的 userdb 盖掉 Mac 词库。临时打开开关就跳过这一步；部署末尾代码再执行 `FileManager.syncSandboxUserDataDirectoryToAppGroup(override: true)`，把「应用文件」整份拷进键盘容器。关回去是为了以后每次部署不再反着冲掉键盘新学的词。

## 5. 验证

```sh
# 看手机目录
printf 'cd Rime\nls -la\nexit\n' | uv run python -m pymobiledevice3 apps afc dev.fuxiao.app.Hamster --documents

# 看用户词库（应为 000067.ldb / 000069.ldb / 000070.log / CURRENT / LOCK / LOG / LOG.old / MANIFEST-000068，000069.ldb 约 1.6 MB）
printf 'cd Rime\nls -la rime_ice.userdb\nexit\n' | uv run python -m pymobiledevice3 apps afc dev.fuxiao.app.Hamster --documents

# 拉回某个文件比 md5
uv run python -m pymobiledevice3 apps pull dev.fuxiao.app.Hamster \
  /Documents/Rime/default.custom.yaml /tmp/chk.yaml --documents
md5 /tmp/chk.yaml "$SRC/default.custom.yaml"
```

判定标准：

- `build/rime_ice.table.bin` 的大小与 Mac 重新部署后一致（2026-12-20 那次是 60,663,304 字节）
- `user.yaml` 的 `last_build_time` 刷新成刚才的时间
- 手机上打 `xi mu yuan` 能看到学过的「溪木源」

## 6. 已知注意事项

- **不要用仓输入法的「输入方案设置」界面改方案**。那个界面会重写 `default.custom.yaml`（App 自己的提示：注释信息会丢失），Mac 带过去的半角符号、Shift 切换、逗号句号翻页补丁会被洗掉。要改方案就手改文件，改完按第 3 节重新推送。
- **会覆盖手机已有的用户词库**。推 `rime_ice.userdb/` 就是把 Mac 的词条（2026-12-20 时有 6895 条）盖过去，手机上没同步过的词会丢。想保留手机那几个词，就跳过 `rime_ice.userdb`。
- **手机用户词库平常不在「应用文件」里**。键盘扩展写的是键盘容器。只有 App 的「文件管理 → 拷贝键盘词库文件至应用」按钮，或者关闭开关状态的一次重新部署，才会让 userdb 出现在 `Documents/Rime`。
- **iCloud 同步与跨设备合并**。手机的 `build/hamster.yaml` 里 `general/enableAppleCloud: false`，而且 `general/regexOnCopyFile` 含 `^.*[.]userdb.*$`，iCloud 拷贝会过滤掉 userdb。真要跨设备合并词库得用 App 的「RIME 同步」（要求 `installation.yaml` 写 `sync_dir`，指向 iCloud 容器路径），官方文档说二进制词库走 iCloud 拷贝会冲突受损。
- **不需要开发者模式**。iOS 17 起 `xcrun devicectl` 读 App 容器要求手机打开「开发者模式」（否则报 `com.apple.dt.CoreDeviceError error 10005`）；这套流程用的 `pymobiledevice3` 走 AFC / house_arrest 通道（Finder 文件共享用的那条），只要配对信任 + 手机解锁即可。

## 7. 回滚

把第 2 步的备份推回同一路径（照第 3 节的循环，本地源换成备份目录），再按第 4 节顺序部署一次。

## 8. 2026-12-20 那次执行记录

| 项 | 值 |
|---|---|
| Mac 雾凇拼音 | `a324536`（2026-12-14） |
| 手机推送条目 | 30 个（25 个文件 + 5 个目录），0 失败 |
| 推送的 `rime_ice.userdb` | `000067.ldb` 389,368 + `000069.ldb` 1,633,546 + `000070.log` 9,653 等 8 个文件 |
| 部署后手机 `build/rime_ice.table.bin` | 60,663,304 字节（03:36） |
| 备份（已删） | `iphone-backup-20261220/`，137 个文件 |
