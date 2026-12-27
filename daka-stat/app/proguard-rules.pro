# 页面全部由 WebView 内的本地 HTML 实现，Java 侧只有 MainActivity。
# 如后续加入 @JavascriptInterface 桥接方法，请在此保留：
# -keepclassmembers class com.doubao.daka.** {
#     @android.webkit.JavascriptInterface <methods>;
# }
