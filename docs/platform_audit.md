# Flutter Mini-Program Platform — কোড রিভিউ ও উন্নয়ন পরিকল্পনা

> এটি সংশোধনের আগের অডিট। প্রস্তুতি ও Milestone 7–10-এর পরিবর্তন, পরীক্ষার ফল এবং বাকি যাচাই [স্ট্যাবিলিটি রিপোর্টে](platform_stability_report.md) দেখুন।

**৭ ডিসেম্বর ২০২৬ · `main` · `96ef248` · Android অগ্রাধিকার**

`mini_program_ui` দিয়ে লেখা Dart থেকে tooling স্থির JSON ও assets বানায়। Flutter host-এর SDK সেই ফাইল যাচাই করে UI দেখায়, state রাখে এবং host-এর অনুমতি অনুযায়ী কাজ চালায়। রিভিউতে ধরে নিয়েছি একই ফোনে ব্যবহারকারী একাধিক mini-program খুলবেন, একই অ্যাপে ফিরে আসবেন, লম্বা তালিকা দেখবেন এবং মাঝেমধ্যে নেটওয়ার্ক হারাবেন।

**সিদ্ধান্ত — পরের milestone-এ session, navigation এবং পুনরায় অ্যাপ খোলার নির্ভরযোগ্যতা ঠিক করুন।** এগুলো একজন ব্যবহারকারীর স্বাভাবিক কাজেও ঘটেছে। নতুন state management package, nested home বা নতুন native capability যোগ করার প্রয়োজন নেই এই সমস্যাগুলো সমাধান করতে।

## যাচাইয়ের ফল

| অংশ | পাস | ফেল | পর্যবেক্ষণ |
|---|---:|---:|---|
| SDK | 655 | 4 | চারটিই architecture test |
| Tooling | 332 | 1 | CLI help-এর প্রত্যাশিত লেখা পুরোনো |
| Pure-Dart UI | 143 | 0 | পূর্ণ package suite |
| Contracts | 99 | 0 | পূর্ণ package suite |
| Local backend | 31 | 0 | বিদ্যমান handler tests |
| MP-only / Super / Partner host | 68 / 14 / 13 | 0 | Flutter widget ও unit tests |
| VS Code extension | 37 | 0 | TypeScript compile ও Node tests |
| **মোট** | **1,392** | **5** | অতিরিক্ত পরীক্ষাগুলো এই হিসাবে নেই |

- **Static analysis** — চারটি Dart/Flutter package, পাঁচটি demo-র directory, MP-only host ও backend-এ কোনো issue পাওয়া যায়নি। Partner ও Super host-এর একই `secure_api_service.dart:132` লাইনে একটি করে `use_null_aware_elements` info এসেছে। এই দুই host-এর আগে থেকেই পরিবর্তিত স্থানীয় analyzer configuration ব্যবহার হয়েছে।
- **Delivery validation** — ০ error, ৭ warning। পাঁচটি authored demo-র version স্থানীয় backend-এ নেই। `feedback_form` ও `profile_center` policy-র সঙ্গে একই ID-র authored manifest নেই। ভিন্ন sample set রাখলে তাকে আলাদাভাবে চিহ্নিত করুন। এগুলো VPS-এর অবস্থা সম্পর্কে তথ্য দেয় না।
- **প্রমাণের ধরন** — “পরীক্ষায় দেখা” মানে আলাদা local fixture দিয়ে বর্তমান আচরণ পর্যবেক্ষণ করা হয়েছে। “কোড রিভিউ” মানে source থেকে ঝুঁকি চিহ্নিত হয়েছে। এগুলো স্থায়ী regression test হিসেবে এখনও যোগ হয়নি।

## আগে ঠিক করা দরকার

### ১. লগআউটের পরে পুরোনো refresh সেশন ফিরিয়ে আনছে

**পরীক্ষায় দেখা।** একটি বৈধ test session থেকে refresh শুরু করে response আটকে রাখা হয়। Sign-out শেষ হলে memory ও storage দুটোই খালি ছিল। পুরোনো refresh সফল হওয়ার পর আবার `authenticated=true` ও `stored=true` হয়েছে। ফোন অন্য কাউকে দেওয়ার সময় ব্যবহারকারী লগআউটের ওপর নির্ভর করতে পারবেন না।

**সমাধান।** প্রতি app-এর জন্য চলমান auth কাজের একটি ক্রমসংখ্যা রাখুন। Logout শুরুতেই আগের কাজ বাতিল হিসেবে চিহ্নিত করুন। একই session-এর concurrent refresh একবার চালান। Restore, sign-in ও refresh-এর পুরোনো ফল যেন memory, storage বা snapshot বদলাতে না পারে। একই app-এর storage write ও delete ক্রমানুসারে শেষ করুন।

**যাচাই।** Logout-এর আগে শুরু হওয়া refresh পরে সফল বা ব্যর্থ হলেও session খালি থাকবে। নতুন user sign-in করলে আগের user-এর response তাকে বদলাবে না।

[Refresh ও sign-out](../packages/mini_program_sdk/lib/auth/runtime/controller/refresh.dart#L25) · [Session লেখা](../packages/mini_program_sdk/lib/auth/runtime/controller/session_updates.dart#L14)

### ২. Host বদলালে পুরোনো navigation নতুন অ্যাপের ওপর চলে আসছে

**পরীক্ষায় দেখা।** একই `MiniProgramHost`-এ A-এর detail screen-এর request আটকে B খোলা হয়। B-এর home দেখা যাওয়ার পরে A-এর response ছাড়লে `Product: p1` দেখা যায় এবং B-এর home সরে যায়। Flutter widget তখনও mounted থাকে, তাই শুধু `mounted` পরীক্ষা যথেষ্ট নয়।

**সমাধান।** Initial load-এর বিদ্যমান `_loadGeneration` navigation-এও ব্যবহার করুন। ছয়টি asynchronous open, push, replace ও reset পথে screen stack বদলানোর আগে generation এবং active app মিলিয়ে নিন। একই app-এ দ্রুত দুটি navigation হলে কোনটি কার্যকর হবে তার নিয়মও স্থির করুন।

**যাচাই।** A → B switch, একই app reload এবং back চলাকালীন পুরোনো response এলে বর্তমান screen ও stack অপরিবর্তিত থাকবে।

[Host restart](../packages/mini_program_sdk/lib/host_runtime/host_state.dart#L207) · [Router push](../packages/mini_program_sdk/lib/host_runtime/navigation.dart#L263) · [Initial load-এর বিদ্যমান পরীক্ষা](../packages/mini_program_sdk/lib/host_runtime/loading.dart#L35)

### ৩. চাওয়া app ID এবং manifest-এর ID একই কি না যাচাই দরকার

**কোড রিভিউ।** Loader চাওয়া ID দিয়ে manifest ও entry screen আনে। Host পরে manifest-এর ID দিয়ে state policy, cache, auth এবং capability policy বেছে নেয়। ভুল ফোল্ডারে অন্য অ্যাপের manifest আপলোড হলে এই দুই পরিচয় আলাদা হতে পারে। বর্তমান host validation-এ requested ID-টি পাস করা হয় না।

**সমাধান।** Discovery, fresh load এবং cached load-এ একই ID check করুন। অমিল হলে cache লেখা, screen আনা বা host service চালুর আগেই নির্দিষ্ট error দিন। Host-এর নির্বাচিত ID-কে runtime-এর পরিচয় হিসেবে রাখুন।

**যাচাই।** ID না মিললে provider, auth restore ও cache write-এর call count শূন্য থাকবে। Fresh এবং cached উভয় পথের জন্য পরীক্ষা রাখুন।

[Load pipeline](../packages/mini_program_sdk/lib/delivery_loading/pipeline.dart#L14) · [Host validation](../packages/mini_program_sdk/lib/delivery_loading/validation.dart#L4) · [Policy নির্বাচন](../packages/mini_program_sdk/lib/host_runtime/rendering.dart#L46)

### ৪. দ্বিতীয়বার খুললে lazy section খালি থাকে

**পরীক্ষায় দেখা।** Default `once: true` দিয়ে একই app, screen ও section দুইবার খোলা হয়েছে। প্রথমবার API একবার চলেছে এবং data দেখা গেছে। Runtime dispose করে নতুন state manager দিয়ে খোলার পর মোট API call একটিই ছিল। নতুন state-এ data ছিল না, UI-তেও দেখায়নি।

**কারণ ও সমাধান।** “একবার চালানো হয়েছে” তথ্যটি global set-এ থেকে যায়। নতুন runtime-এও সেটি দেখে success দেখায়। এই তথ্য runtime-এর সঙ্গে রাখুন। Target state হারালে বা reset হলে পুনরায় load করুন। একইভাবে `lazy.chunk`-এর global registry-তে একই app-এর দুই host একে অন্যের registration বদলে দিতে পারে। Registry-ও host অনুযায়ী আলাদা করুন।

**যাচাই।** একই session-এ rebuild হলে একবার request হবে। Close → reopen করলে নতুন state পূরণ হবে। দুই host পাশাপাশি খোলা থাকলে একটির Load more অন্যটিতে কাজ করবে না।

[Default](../packages/mini_program_ui/lib/src/features/lazy/lazy_nodes.dart#L17) · [Section skip](../packages/mini_program_sdk/lib/rendering/mp_runtime/widgets/lazy/section.dart#L46) · [Global registry](../packages/mini_program_sdk/lib/rendering/mp_runtime/widgets/lazy/models.dart#L45)

### ৫. সার্ভার সাময়িকভাবে বন্ধ থাকলেও session মুছে যায়

**পরীক্ষায় দেখা।** Expired access token refresh করতে গিয়ে test server থেকে `503` এলে storage খালি পাওয়া গেছে। বর্তমানে সব failure একইভাবে session মুছে দেয়। Restore-এর সময় connector না থাকলেও expired session মুছে যায়।

**সমাধান।** Backend চুক্তিতে নির্দিষ্ট invalid বা revoked refresh credential হলে session মুছুন। Timeout, offline, `429` ও সাময়িক `5xx` হলে expired token দিয়ে request পাঠাবেন না। নিরাপদ storage-এ refresh করার তথ্য রেখে পুনরায় চেষ্টা করার সুযোগ দিন। Authenticated, temporarily unavailable ও signed out অবস্থা আলাদা দেখান।

**যাচাই।** বিদ্যমান `401` test বজায় রেখে `503 → retry → success`, timeout এবং offline restore যোগ করুন।

[Refresh failure](../packages/mini_program_sdk/lib/auth/runtime/controller/refresh.dart#L33) · [Restore](../packages/mini_program_sdk/lib/auth/runtime/controller/restoration.dart#L28) · [বিদ্যমান test](../packages/mini_program_sdk/test/mini_program_auth_test.dart#L145)

### ৬. অসম্পূর্ণ আপডেটে কার্যকর offline কপি হারায়

**পরীক্ষায় দেখা।** `staleWhileError` সক্রিয় থাকা অবস্থায় `1.0.0` অনলাইনে ও অফলাইনে খোলা গেছে। এরপর `1.1.0` manifest এসেছে, কিন্তু entry screen ডাউনলোড ব্যর্থ হয়েছে। পুনরায় offline হলে অ্যাপ খোলেনি। Cached manifest তখন `1.1.0`, অথচ সম্পূর্ণ screen আছে শুধু `1.0.0`-এর।

**সমাধান।** Discovery-তে দেখা সর্বশেষ version এবং সফলভাবে খোলা version আলাদাভাবে রাখুন। Manifest ও entry screen দুটো যাচাই করে তারপর offline কপির version বদলান। পুরোনো কপি ব্যবহারের সময়ও host policy, expiry, `noCache` ও অনুমোদিত network error-এর নিয়ম বজায় রাখুন।

**যাচাই।** উপরোক্ত ধাপে offline-এ `1.0.0` খুলবে। সম্পূর্ণ update সফল হলে `1.1.0` খুলবে। অনুমতি বাতিল বা মেয়াদ শেষ হলে পুরোনো কপি খোলা যাবে না।

[Manifest cache](../packages/mini_program_sdk/lib/delivery_loading/manifest_cache.dart#L13) · [Screen cache](../packages/mini_program_sdk/lib/delivery_loading/screen_cache.dart#L12) · [Discovery cache](../packages/mini_program_sdk/lib/discovery_runtime/cache.dart#L9)

### ৭. Binding-এর ভেতরের সাধারণ লেখা আবার binding হিসেবে বদলে যায়

**পরীক্ষায় দেখা।** Template `{{state.title}} / {{state.other}}`, title-এর আক্ষরিক মান `{{state.other}}` এবং other-এর মান `ABC` দিলে ফল এসেছে `ABC / ABC`। প্রথম অংশে ব্যবহারকারীর আসল লেখাটি হারিয়েছে। পরপর `replaceAll` চালানোর ফলে এটি হয়।

**সমাধান।** মূল template-এ একবার `replaceAllMapped` চালিয়ে প্রতিটি মূল match একবার resolve করুন। পুরো value একটি binding হলে বর্তমান typed result রাখুন। LaTeX-এর nested braces-এর নিয়ম আলাদা রাখুন।

**যাচাই।** উপরোক্ত উদাহরণে ফল হবে `{{state.other}} / ABC`। বাংলা, একই binding বারবার ব্যবহার, map/list value ও LaTeX-এর পরীক্ষা রাখুন।

[Binding resolver](../packages/mini_program_sdk/lib/rendering/mp_runtime/bindings.dart#L88)

## পরবর্তী সংশোধন ও উন্নয়ন

### ৮. Build-এর সময় যে screen গ্রহণ করা হয়, SDK সেটি প্রত্যাখ্যান করতে পারে

**পরীক্ষায় দেখা।** `Mp.column`-এ ৫০০ ও ৫০১টি text child দিয়ে JSON বানিয়ে tooling-এর `validateArtifactScreen` এবং SDK-এর `MpScreenValidator` চালিয়েছি। প্রথমটি দুই ক্ষেত্রেই গ্রহণ করেছে। SDK ৫০১টি child প্রত্যাখ্যান করেছে। এই নির্দিষ্ট পরীক্ষায় পুরো publish command চালানো হয়নি।

**সমাধান।** সর্বোচ্চ child, node, depth ও payload size-এর সীমা pure-Dart contracts-এ একবার সংজ্ঞায়িত করুন। Build ও verify-তে প্রতিটি screen-এর জন্য একই প্রাথমিক নিয়ম প্রয়োগ করুন। SDK runtime-এর পূর্ণ validation রাখুন। Error-এ screen ID, ভুল node-এর path, পাওয়া সংখ্যা ও সীমা দেখান।

**যাচাই।** ৫০০/৫০১ child সহ boundary fixture দুই validator-এ একই ফল দেবে। `mini_program_ui` Flutter ছাড়াই চলবে।

[Authoring](../packages/mini_program_ui/lib/src/features/layout/layout_nodes.dart#L7) · [Tooling check](../packages/mini_program_tooling/lib/src/artifact_pipeline/shared/document_validation.dart#L71) · [SDK check](../packages/mini_program_sdk/lib/rendering/mp_runtime/validation/screen_validator.dart#L288)

### ৯. Local backend-এ asset ও Publisher API contract পাওয়া যায় না

**পরীক্ষায় দেখা।** একই অস্থায়ী artifact directory-তে তিনটি ফাইল রেখে সরাসরি Shelf handler চালানো হয়েছে। `screens/home.json` পেয়েছে ২০০, `assets/data/menu.json` এবং `publisher_backend.json` পেয়েছে ৪০৪। SDK contract-এর ৪০৪-কে “API নেই” ধরে। Preview server-এ এই দুই route আছে। Repo-র local backend ও tooling-এর backend template-এ দুটোই অনুপস্থিত।

**সমাধান।** দুই handler-এ একই সীমিত artifact route দিন। নির্দিষ্ট app/version-এর public assets ও contract-ই পরিবেশন করুন। MIME type ও file size ঠিক রাখুন। একই fixture দিয়ে preview এবং local publish উভয় পথ পরীক্ষা করুন।

**যাচাই।** Sample menu, image ও বৈধ contract পাওয়া যাবে। অনুপস্থিত optional contract ৪০৪ থাকবে। Local backend-এর এই ফল থেকে VPS-এর configuration সম্পর্কে সিদ্ধান্ত নেওয়া যায় না।

[Local handler](../backend/local_backend_service/lib/src/local_backend_handler.dart#L149) · [Backend template](../packages/mini_program_tooling/templates/backend_workspace/backend/local_backend_service/lib/src/local_backend_handler.dart#L149) · [Preview](../packages/mini_program_tooling/lib/src/preview_runtime/server/runtime.dart#L151) · [SDK-তে ৪০৪](../packages/mini_program_sdk/lib/network/static_delivery/http/publisher_backend.dart#L15)

### ১০. Static publish ব্যর্থ হলে আগের output হারাতে পারে

**কোড রিভিউ।** `publish --target static --clean` হলে build শুরুর আগেই ঐ app-এর আগের output folder মুছে দেওয়া হয়। পরের build ব্যর্থ হলে পুরোনো version ও latest স্থানীয় output-এ থাকে না। এটি explicit `--clean`-এর আচরণ। সাধারণ publish-এ এই cleanup হয় না।

**সমাধান।** আগে অস্থায়ী directory-তে build ও verify শেষ করুন। সফল হলে শুধু নির্ধারিত app-এর output বদলান। পরিবর্তন ব্যর্থ হলে আগের কপি ফেরানোর ব্যবস্থা রাখুন। এখন থেকে যাচাই চলাকালে last-good output folder-এ `--clean` ব্যবহার এড়িয়ে চলুন।

**যাচাই।** ইচ্ছাকৃতভাবে ব্যর্থ build fixture-এ আগের latest, version files এবং অন্য app অক্ষত থাকবে।

[Publish order](../packages/mini_program_tooling/lib/src/publishing/static/coordinator.dart#L20) · [Cleanup](../packages/mini_program_tooling/lib/src/publishing/static/cleanup.dart#L16) · [বিদ্যমান staging](../packages/mini_program_tooling/lib/src/artifact_pipeline/build/coordinator.dart#L192)

### ১১. State batch-এ অপ্রাসঙ্গিক data-ও বারবার কপি ও মাপা হয়

**স্থানীয় debug পরিমাপ।** প্রতিবার শুধু `qty` ও `total` বদলে ১০০টি batch, দুইবার করে চালানো হয়েছে। ১০টি warm-up শেষে অন্য data না থাকলে ৭–১১ ms, অপরিবর্তিত ৫১০,০০০ ASCII character চারটি branch-এ থাকলে ৫১৭–৭৪৩ ms লেগেছে। এগুলো Windows Flutter test-এর মোট সময়। Android release frame time হিসেবে ব্যবহার করা যাবে না।

**সমাধান।** একক update-এর বিদ্যমান branch metrics পুনর্ব্যবহার করুন। Batch-এ প্রথমবার পরিবর্তিত প্রতিটি top-level branch-এর আগের মান সংরক্ষণ করে শুধু পরিবর্তিত branch পুনরায় মাপুন। Nested rollback, quota ও একবার notification দেওয়ার আচরণ বজায় রাখুন।

**যাচাই।** একই benchmark আগে ও পরে চালান। ব্যর্থ nested batch-এ data ও revision অপরিবর্তিত থাকবে। Android profile mode-এ cart quantity দ্রুত বদলে frame time পরিমাপ করুন।

[Batch checkpoint](../packages/mini_program_sdk/lib/state/live_state/batching.dart#L5) · [একক update](../packages/mini_program_sdk/lib/state/live_state/batching.dart#L46) · [JSON size হিসাব](../packages/mini_program_sdk/lib/state/live_state/limits.dart#L12)

### ১২. Pagination-এ পুরোনো ফল, আংশিক state এবং বড় তালিকার খরচ

**কোড রিভিউ।** `lazy.chunk`-এর configuration বদলালে generation বাড়ে। কিন্তু Load more পুরোনো request শেষ হওয়ার পরে বর্তমান generation দিয়ে ফল লেখে। Items, cursor ও hasMore আলাদা call-এ লেখা হয়। Quota অতিক্রম করলে আগের state ও UI ভিন্ন হতে পারে। সব loaded row-ই `Column`-এ তৈরি হয়, তাই দীর্ঘ তালিকায় প্রতিটি page-এর সঙ্গে layout-এর কাজও বাড়ে।

**সমাধান।** Request শুরুর generation ধরে রাখুন এবং প্রতিটি asynchronous ধাপের পরে মিলিয়ে নিন। পরবর্তী page-এর data আগে হিসাব করে `batchUpdates`-এ একসঙ্গে লিখুন। সফল হলেই UI ও cache বদলান। বড় vertical list-এর জন্য scroll owner অনুযায়ী `SliverList` বা builder ব্যবহার করুন। বিদ্যমান row identity রাখুন।

**যাচাই।** A-এর Load more চলাকালে B-এর configuration, retry চলাকালে dispose, quota failure ও ৫০০-row scroll পরীক্ষা করুন। ব্যর্থ page-এর পরে আগের rows থাকবে এবং retry করা যাবে।

[Load more](../packages/mini_program_sdk/lib/rendering/mp_runtime/widgets/lazy/chunk.dart#L226) · [State write](../packages/mini_program_sdk/lib/rendering/mp_runtime/widgets/lazy/chunk.dart#L339) · [Row rendering](../packages/mini_program_sdk/lib/rendering/mp_runtime/widgets/lazy/chunk.dart#L464) · [Repeat](../packages/mini_program_sdk/lib/rendering/mp_runtime/widgets/collections.dart#L54)

### ১৩. Android-এ download ও API cache-এর memory সীমা

**কোড রিভিউ।** Static transport সম্পূর্ণ response memory-তে নেয়। তারপর UTF-8 decode ও JSON parse হয়। Screen-এর ১ MiB নিয়ম তারও পরে চলে। আলাদাভাবে Publisher API-র cache-enabled GET-এ TTL পেরোলে ফল আর ব্যবহার হয় না, কিন্তু বেশি সংখ্যক আলাদা URL-এর পুরোনো entry connector dispose হওয়া পর্যন্ত থেকে যেতে পারে।

**সমাধান।** Manifest, screen, data asset ও media-এর জন্য উপযুক্ত আলাদা byte limit দিন। Stream পড়ার সময়ই সীমা প্রয়োগ করুন। GET cache-এ মেয়াদোত্তীর্ণ entry সরান এবং মোট entry বা byte সীমা রাখুন। আলাদা asset ও JSON-এর জন্য একই সীমা চাপানোর প্রয়োজন নেই।

**যাচাই।** বড় বৈধ asset, অতিরিক্ত বড় screen এবং দীর্ঘ search session দিয়ে peak memory ও cache size মাপুন। প্রত্যাখ্যাত response cache-এ যাবে না।

[HTTP transport](../packages/mini_program_sdk/lib/network/static_delivery/http/transport.dart#L11) · [Decode](../packages/mini_program_sdk/lib/network/static_delivery/http/loading.dart#L42) · [Payload check](../packages/mini_program_sdk/lib/rendering/mp_runtime/validation/actions/overlays.dart#L45) · [GET cache](../packages/mini_program_sdk/lib/network/publisher_api/connector/endpoint_routing.dart#L113)

### ১৪. পাঁচটি failing test এবং CI-এর ফাঁক

| Test | বর্তমান ফল | কী ঠিক করবেন |
|---|---|---|
| [Host architecture](../packages/mini_program_sdk/test/host_runtime_architecture_test.dart#L9) | ১৪৫ লাইন, শর্ত ১৪৫-এর কম | Public widget-এ runtime logic ঢুকেছে কি না সরাসরি পরীক্ষা করুন |
| [Validator architecture](../packages/mini_program_sdk/test/validator_architecture_test.dart#L112) | ৮৯ helper, প্রত্যাশিত ৮৮ | Duplicate declaration ও নির্দিষ্ট helper-এর ownership পরীক্ষা রাখুন |
| [Widget file list](../packages/mini_program_sdk/test/widget_runtime_architecture_test.dart#L19) | `canvas`, `interaction`, `motion`, `scroll_sections` প্রত্যাশিত তালিকায় নেই | Directory ও renderer-এর part registration মিলিয়ে দেখুন |
| [Widget dispatch](../packages/mini_program_sdk/test/widget_runtime_architecture_test.dart#L103) | ২২৪ লাইন, শর্ত ২২০-এর কম | Dispatcher-এর দায়িত্ব এবং feature implementation-এর সীমানা পরীক্ষা করুন |
| [CLI help](../packages/mini_program_tooling/test/cli_runtime_parity_test.dart#L36) | নতুন LaTeX command fixture-এ নেই | Help ও command registry মিলিয়ে test রাখুন |

**প্রভাব।** বর্তমান suite পুরোপুরি পাস করছে না। সংখ্যার সীমা বাড়িয়ে দিলে একই ধরনের ব্যর্থতা আবার আসবে। গুরুত্বপূর্ণ architecture ও public command contract-এর পরীক্ষা বজায় রাখুন।

**CI।** [GitHub smoke workflow](../.github/workflows/repo-smoke.yml#L42)-এ backend, SDK, Super ও Partner host চলে। [Release script](../tools/verify_mp_engine_release.ps1#L109)-এ থাকা contracts, UI, tooling, MP-only host ও extension test-ও CI-তে অন্তর্ভুক্ত করুন। দীর্ঘ tooling suite আলাদা job-এ চলতে পারে। Release-এর আগে সব suite পাস করা উচিত।

### ১৫. CLI-এর version ও help একাধিক জায়গায় আলাদাভাবে লেখা

**পরীক্ষায় দেখা।** Tooling pubspec-এ `0.7.22`। সরাসরি `capabilities --json` চালালে `0.7.10` এসেছে। `publisher-api contract init/validate/smoke` প্রতিটি দুবার আছে। Root help-এ Bluetooth ও NFC নেই, অথচ subcommand-এর help-এ আছে। VS Code এই metadata দিয়ে CLI সনাক্ত করে।

**সমাধান ও যাচাই।** Release-এর সময় pubspec থেকে version তৈরি করুন। Command তালিকা এক জায়গায় রাখুন। Test-এ pubspec-এর সঙ্গে ফল মিলিয়ে দেখুন, duplicate command নিষিদ্ধ করুন এবং Android ও Flutter-only LaTeX দুই ধরনের help যাচাই করুন।

[Pubspec](../packages/mini_program_tooling/pubspec.yaml#L3) · [Version constant](../packages/mini_program_tooling/lib/src/cli/miniprogram_cli_constants.dart#L3) · [JSON](../packages/mini_program_tooling/lib/src/cli/json_output_helpers.dart#L62) · [Root help](../packages/mini_program_tooling/lib/src/cli/usage_helpers.dart#L24) · [Subcommand](../packages/mini_program_tooling/lib/src/cli/host_partner_commands.dart#L110) · [VS Code](../packages/mini_program_vscode/src/extensionSupport/cliCapabilities.ts#L139)

## বাস্তব কাজ দিয়ে যাচাই

**১৬. Food Order-কে পূর্ণ উদাহরণ বানান।** এই repo-র [menu](../mini_programs/food_order/mp/screens/food_order_home.dart#L40) থেকে সরাসরি cart খোলে। [Cart](../mini_programs/food_order/mp/screens/food_order_cart.dart#L10)-এ দুটি নির্দিষ্ট item ও ৪৪০ টাকা লেখা আছে। ফলে state, backend, pagination, retry ও navigation একসঙ্গে ঠিক আছে কি না এই demo দিয়ে বোঝা যায় না।

একটি mock Publisher API দিয়ে menu → search → add/remove → quantity → cart → order draft → status flow চালান। Item ID দিয়ে row identity রাখুন। চূড়ান্ত মূল্য ও order validation backend-এ করুন। একই submit দুইবার হলে একটিই order তৈরি হবে। Checkout-এর সময় network বিচ্ছিন্ন হওয়া, পুনরায় অ্যাপ খোলা, বাংলা text scaling, ছোট Android screen ও back navigation অন্তর্ভুক্ত করুন। বাস্তব payment প্রয়োজন নেই।

## প্রস্তাবিত milestone

| ক্রম | কাজ | শেষ হওয়ার প্রমাণ |
|---|---|---|
| প্রস্তুতি | ১৪–১৫। ব্যর্থ test ও CLI metadata ঠিক করা | বিদ্যমান সব suite পাস, CLI version ও help একমত |
| **Milestone 7 — Runtime lifecycle** | ১–৫ ও ৭। App identity, auth, navigation, lazy session এবং binding | Logout, A → B, reopen, 503 ও literal text-এর স্থায়ী regression tests পাস |
| **Milestone 8 — Delivery ও offline** | ৬, ৮–১০। Cache, validation, local backend, publish | অসম্পূর্ণ update-এ পুরোনো অনুমোদিত কপি থাকে। Preview ও local handler একই artifact পড়তে পারে |
| **Milestone 9 — Android performance** | ১১–১৩। State batch, pagination ও memory | একই device ও dataset-এ আগে/পরের frame time, peak memory এবং batch সময় রেকর্ড করা হয়েছে |
| **Milestone 10 — Food Order** | ১৬। Mock API-সহ সম্পূর্ণ ব্যবহারকারীর যাত্রা | বাস্তব Android ফোনে reopen, retry, cart ও duplicate submit যাচাই হয়েছে |

### যা বজায় রাখা উচিত

- Pure-Dart authoring, host-এর নিয়ন্ত্রণে capability, আলাদা Publisher API এবং versioned artifacts বজায় রাখুন।
- বর্তমান state store-এর path watcher, batch rollback ও quota কাজে লাগান। এই রিভিউতে পুরো store বদলানোর কারণ পাইনি।
- LaTeX adapter optional রাখুন। SDK বা সব host-এ KaTeX বাধ্যতামূলক করার প্রয়োজন নেই।

### পরীক্ষা পুনরায় চালাতে

Repo root থেকে PowerShell-এ নিচের commands চালানো যায়। এখানে package dependencies ও VS Code-এর node_modules আগে থেকেই প্রস্তুত ধরে নেওয়া হয়েছে।

```powershell
foreach ($project in @('packages/mini_program_contracts', 'packages/mini_program_ui', 'backend/local_backend_service')) {
  Push-Location $project
  try { dart test -r expanded --concurrency=3 } finally { Pop-Location }
}
foreach ($project in @('packages/mini_program_sdk', 'hosts/mp_only_host', 'hosts/super_app_host', 'hosts/partner_app_host')) {
  Push-Location $project
  try { flutter test --no-pub -r expanded --concurrency=2 } finally { Pop-Location }
}
Push-Location packages/mini_program_tooling
try {
  dart test --concurrency=1 --timeout=2m -r expanded
  dart bin/validate_delivery.dart --repo-root ../.. --output text
  dart run bin/miniprogram.dart capabilities --json
} finally { Pop-Location }
Push-Location packages/mini_program_vscode
try { npm.cmd test } finally { Pop-Location }
```

এগুলো বিদ্যমান test suite ও CLI checks। উপরের আলাদা পর্যবেক্ষণগুলো পুনরায় চালাতে সংশ্লিষ্ট “যাচাই” ধাপ অনুযায়ী নতুন test লিখতে হবে।

### পরিধি ও সীমা

১,৪২৮টি tracked file-এর repository map থেকে প্রধান execution path, package boundary, CI, templates, example ও test বেছে গভীরভাবে দেখা হয়েছে। প্রতিটি file line-by-line পড়া হয়নি। Android native adapter-এর সব Kotlin path, বাস্তব ফোন, emulator, APK, iOS, production traffic, VPS, Lumi BD বা পৃথক Mini App Store repository এই রিভিউতে চালানো বা যাচাই করা হয়নি। এটি স্থানীয় code review ও functional test report। কোনো runtime fix বা release এই রিপোর্টের অংশ হিসেবে করা হয়নি।
