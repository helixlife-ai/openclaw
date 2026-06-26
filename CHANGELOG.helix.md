# Local Changelog

本文件记录本地手动修改内容，供后续作为提示词复现使用。

---

## [2026-06-25] macOS 12 / Safari 15 兼容性修复

### 背景

Docker 容器部署后，macOS 12（Safari 15.x）访问 Control UI 报错：
- `SyntaxError: Unexpected token '{'`（promiseReactionJob，无堆栈）
- `TypeError: undefined is not a function` near `.toSorted(...)`

Safari 15 缺少多个现代 JS API，导致页面崩溃。

### 修改文件

#### `ui/vite.config.ts`

在 `optimizeDeps` 和 `build` 两处加入 `target: ["safari14"]`，让 esbuild 降级处理 class static blocks 等语法：

```diff
     optimizeDeps: {
       include: ["lit/directives/repeat.js"],
+      esbuildOptions: {
+        target: ["safari14"],
+      },
     },
     build: {
       outDir: path.resolve(here, "../dist/control-ui"),
       emptyOutDir: true,
       sourcemap: true,
+      target: ["safari14"],
       chunkSizeWarningLimit: 1024,
     },
```

#### `ui/index.html`

在 `</head>` 前插入内联 polyfill script，覆盖 Safari 15 缺失的运行时 API：

| API | Safari 支持版本 |
|---|---|
| `Array.prototype.at` | 15.4+ |
| `String.prototype.at` | 15.4+ |
| `Array.prototype.findLast` / `findLastIndex` | 15.4+ |
| `Array.prototype.toSorted` | 16.0+ |
| `Array.prototype.toReversed` | 16.0+ |
| `Array.prototype.toSpliced` | 16.0+ |
| `Object.hasOwn` | 15.4+ |
| `structuredClone` | 15.4+ |

```html
<script>
  (function () {
    var AP = Array.prototype;
    if (!AP.at) {
      AP.at = function (i) {
        var n = this.length;
        var idx = Math.trunc(i) || 0;
        if (idx < 0) idx += n;
        return idx < 0 || idx >= n ? undefined : this[idx];
      };
      if (String.prototype.at === undefined) {
        String.prototype.at = AP.at;
      }
    }
    if (!AP.findLast) {
      AP.findLast = function (fn, ctx) {
        for (var i = this.length - 1; i >= 0; i--) {
          if (fn.call(ctx, this[i], i, this)) return this[i];
        }
      };
      AP.findLastIndex = function (fn, ctx) {
        for (var i = this.length - 1; i >= 0; i--) {
          if (fn.call(ctx, this[i], i, this)) return i;
        }
        return -1;
      };
    }
    if (!AP.toSorted) {
      AP.toSorted = function (fn) {
        return AP.slice.call(this).sort(fn);
      };
    }
    if (!AP.toReversed) {
      AP.toReversed = function () {
        return AP.slice.call(this).reverse();
      };
    }
    if (!AP.toSpliced) {
      AP.toSpliced = function (start, deleteCount) {
        var arr = AP.slice.call(this);
        var items = AP.slice.call(arguments, 2);
        AP.splice.apply(arr, [start, deleteCount].concat(items));
        return arr;
      };
    }
    if (!Object.hasOwn) {
      Object.hasOwn = function (obj, key) {
        return Object.prototype.hasOwnProperty.call(obj, key);
      };
    }
    if (typeof structuredClone === "undefined") {
      window.structuredClone = function (val) {
        return JSON.parse(JSON.stringify(val));
      };
    }
  })();
</script>
```

### 已知遗留问题（未修复，需改动 CSS）

- `color-mix()` — Safari 16.2+ 才支持，主题颜色会降级为透明/错色，不影响功能
- CSS Container Queries — Safari 16.0+ 才支持，部分响应式布局失效

---

## [2026-05-07] fix: support deepseek-v4

**Commit:** `ec63ce16` by wen2zhou

**变更内容：** 在 DeepSeek plugin 新增两个模型定义。

**文件：** `extensions/deepseek/models.ts`

新增模型：

| 模型 ID | 名称 | 上下文窗口 | 最大输出 | 输入价格（/1M） | 输出价格（/1M） |
|---|---|---|---|---|---|
| `deepseek-v4-flash` | DeepSeek V4 Flash | 1,000,000 | 384,000 | $0.14 | $0.28 |
| `deepseek-v4-pro` | DeepSeek V4 Pro | 1,000,000 | 384,000 | $1.74 | $3.48 |

两个模型均支持：
- `reasoning: true`
- `supportsUsageInStreaming: true`
- `supportsReasoningEffort: true`
- `maxTokensField: "max_tokens"`
- cache read 价格分别为 $0.028 和 $0.145，cache write 均为 $0
