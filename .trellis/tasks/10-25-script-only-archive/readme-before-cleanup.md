# 韩师哆点 Dr.COM 校园网上网自动认证

根目录是部署到 `/etc/drcom` 的独立脚本；LuCI 软件包源码位于 `openwrt/`。

## 独立脚本运行与排错

配置好 `config.sh` 后，在路由器上运行：

```sh
cd /etc/drcom
sh ./auto_login_and_verify.sh
```

也可以直接运行 `sh ./hscas_login.sh`，缺少参数时会调用同目录的
`get_auth_url.sh` 获取授权地址。`get_auth_url.sh` 的标准输出只包含最终 URL，
诊断信息写入标准错误和状态日志。更新时需要一起替换这三个脚本。

认证按 `AUTHORIZE GET`、`CAS POST`、`TICKET GET`、`TICKET VERIFY GET` 分阶段记录。
日志包含 curl 退出码、HTTP 状态码、Location 和响应文件路径；CAS 请求还记录
实际连接 IP、耗时、Content-Type 和响应字节数。密码、Cookie 和完整 ticket 不打印到日志。

默认状态日志为 `/etc/drcom/logs/drcom_status_log.txt`：

```sh
tail -n 100 /etc/drcom/logs/drcom_status_log.txt
```

各阶段的原始响应保留在以下位置（相对于 `/etc/drcom`）：

| 阶段 | 响应正文 | 响应头 |
| --- | --- | --- |
| 获取授权地址 | `responses/authorize_response.json` | `info/authorize_headers.txt` |
| CAS 登录 | `responses/post_response.html` | `info/post_headers.txt` |
| 获取 ticket | `responses/get_response.html` | `info/headers.txt` |
| 验证 ticket | `responses/third_get_response.html` | `info/verify_headers.txt` |

curl 错误分别保存到 `responses/authorize_curl_error.txt` 和对应 HTML 文件旁的
`*.curl-error.txt`。原始响应可能包含会话信息，排错时优先提供状态日志。

HTTP 200 和页面里的 `successRedirectUrl` 字样不能单独证明登录成功。
如果获取 ticket 时仍返回 CAS 登录表单，日志会指出这一点；此时应检查
`config.sh` 中保存的 `LOGIN_POSTBODY`，其中 `execution` 等 CAS 会话数据可能已经失效。

## 本地回归验证

```sh
python tests/test_auth_flow.py
```

需要 Python 3、`sh` 和 `curl`，Windows 可使用 Git for Windows 提供的工具。
测试只访问本机模拟服务，使用临时配置，不会读取真实 `config.sh` 或连接校园网。
