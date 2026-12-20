# 韩师哆点 Dr.COM 校园网上网自动认证

本仓库按纯 Shell 脚本项目归档。
脚本部署目录为 `/etc/drcom`。
本仓库不再包含 LuCI 页面或 IPK 软件包。
旧版源码和发布产物保留在 Git 历史中。
提交 `db8a3c1` 保存了清理前的旧版内容。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `auto_login_and_verify.sh` | 执行完整认证流程 |
| `get_auth_url.sh` | 获取网页授权地址 |
| `hscas_login.sh` | 提交 CAS 登录并验证 ticket |
| `check_network.sh` | 检测网络并触发重连 |
| `check_connection.sh` | 检查认证进程并触发登录 |
| `check_loop.sh` | 每隔 15 秒检测一次网络，共四次 |
| `config_example.sh` | 提供配置示例 |
| `crontab.txt` | 提供每分钟检测的定时任务 |
| `tests/` | 保存本地离线回归测试 |
| `origin/` | 保存原始门户页面的参考文件 |

`origin/` 中的 JavaScript 仅供研究门户流程。
这些文件不提供本项目的管理页面。

## 运行依赖

认证脚本使用 `sh` 和 `curl`。
三个 `check_*.sh` 脚本使用 `/bin/bash`。
示例配置使用 `ifconfig` 获取 WAN 地址。
监测脚本还使用 `ping` 和 `pgrep`。
日志函数使用 `logger` 和 `tee`。
系统还需提供 `awk`、`sed`、`grep`、`cut`、`tr`、`head` 等常用工具。

示例配置按 `inet addr:` 格式提取 IPv4 地址。
如果固件输出格式不同，请调整配置中的取值命令。

## 部署与配置

将根目录的 `.sh` 文件复制到以下目录：

```text
/etc/drcom
```

首次部署时创建配置：

```sh
cd /etc/drcom
cp config_example.sh config.sh
chmod 600 config.sh
chmod +x auto_login_and_verify.sh get_auth_url.sh hscas_login.sh check_network.sh check_connection.sh check_loop.sh
```

编辑 `config.sh`。
填写 WAN 接口、服务器地址、账号和密码。
核对 MAC 地址及接入控制器参数。
按当前门户请求填写 CAS 表单数据。

脚本直接提交 `LOGIN_POSTBODY`。
脚本不会自动刷新 `execution`。
脚本不会自动生成 RSA 密文。
CAS 表单或加密规则变化后，需重新适配配置或脚本。

运行一次手动认证：

```sh
cd /etc/drcom
sh ./auto_login_and_verify.sh
```

确认手动认证成功后，再添加定时任务。
用 `crontab -e` 写入定时任务：

```cron
* * * * * /etc/drcom/check_loop.sh
```

定时任务每分钟启动一次检测循环。
检测循环每隔 15 秒检测一次网络，共四次。

## 独立脚本运行与排错

也可单独运行 CAS 登录脚本：

```sh
cd /etc/drcom
sh ./hscas_login.sh
```

缺少授权地址参数时，脚本调用 `get_auth_url.sh`。
该辅助脚本的标准输出只包含最终 URL。
该辅助脚本将诊断信息写入标准错误和状态日志。
更新认证流程时，请一起替换三个认证脚本。

认证日志使用以下阶段名称：

- `AUTHORIZE GET`：获取授权地址。
- `CAS POST`：提交登录表单。
- `TICKET GET`：获取 ticket。
- `TICKET VERIFY GET`：验证 ticket。

日志记录 curl 退出码、HTTP 状态码和 Location。
日志还记录响应文件路径。
CAS 请求日志包含连接 IP 和耗时。
CAS 请求日志还包含 Content-Type 和响应字节数。
脚本不向诊断日志打印密码、Cookie 或完整 ticket。

查看默认状态日志：

```sh
tail -n 100 /etc/drcom/logs/drcom_status_log.txt
```

下表列出原始响应文件。
表中路径均相对于 `/etc/drcom`。

| 阶段 | 响应正文 | 响应头 |
| --- | --- | --- |
| 获取授权地址 | `responses/authorize_response.json` | `info/authorize_headers.txt` |
| CAS 登录 | `responses/post_response.html` | `info/post_headers.txt` |
| 获取 ticket | `responses/get_response.html` | `info/headers.txt` |
| 验证 ticket | `responses/third_get_response.html` | `info/verify_headers.txt` |

授权请求的 curl 错误保存在以下文件：

```text
responses/authorize_curl_error.txt
```

其余 curl 错误使用 `*.curl-error.txt` 文件。
这些文件位于 HTML 响应文件旁。
原始响应可能包含会话信息。
排错时优先提供状态日志。

HTTP 200 不能单独证明登录成功。
`successRedirectUrl` 字样也不能单独证明登录成功。
如果获取 ticket 时仍返回 CAS 登录表单，日志会提示。
此时请检查 `LOGIN_POSTBODY`。
其中的 `execution` 等 CAS 会话数据可能已经失效。

## 本地回归验证

```sh
python tests/test_auth_flow.py
```

测试需要 Python 3、`sh` 和 `curl`。
Windows 可使用 Git for Windows 提供的工具。
测试只访问本机模拟服务。
测试使用临时配置。
测试不会读取真实 `config.sh`。
测试不会连接校园网。
