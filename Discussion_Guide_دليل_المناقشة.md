# دليل المناقشة: openwifi على FPGA (اقرأه قبل ما تدخل)

## 1. الفكرة في 30 ثانية
- كارت الـ Wi-Fi العادي "صندوق مقفول". openwifi كارت Wi-Fi مفتوح المصدر، كل خطوة فيه مكتوبة Verilog
- الشريحة Zynq فيها جزئين: ARM بيشغّل Linux (يبني الـ packet)، و FPGA (الكود بتاعنا) بيحوّل الـ packet لإشارة والعكس
- كارت الراديو AD9361 بيحوّل الأرقام لموجة على الأنتينا
- شغلنا: نشغّل المشروع في Vivado، نفهم كل بلوك، ونثبت بالـ simulation إنه شغال
- ليه hardware؟ لأن الـ ACK لازم يتبعت في 10–16 ميكروثانية (SIFS)، والـ software مش بيلحق

## 2. البلوكات الـ 6 (فولدر ip)
- tx_intf: بياخد الـ packet من Linux ويديه للمرسل، وبعدين يودّي الإشارة للـ DAC
- openofdm_tx: المرسل
- rx_intf: بياخد العينات من الـ ADC ويديها للمستقبل
- openofdm_rx: المستقبل
- xpu: الـ low MAC (يسمع القناة قبل الإرسال CSMA/CA، يبعت ACK، التوقيت)
- side_ch: بيطلّع معلومات داخلية (CSI) للتحليل

## 3. مسار الإشارة (System flow)
- إرسال: Linux ← tx_intf ← openofdm_tx ← tx_intf ← DAC ← الأنتينا
- استقبال: الأنتينا ← ADC ← rx_intf ← openofdm_rx ← Linux
- xpu جنب الاتنين وبيقرر امتى نبعت

## 4. المرسل في جملة لكل خطوة
packet ← preamble (STF/LTF من ROM) ← SIGNAL (السرعة والطول) ← data + CRC ← scrambler ← convolutional encoder (بتات زيادة لتصحيح الأخطاء) ← puncturing + interleaving ← modulation (BPSK…64-QAM) ← pilots ← IFFT 64 ← cyclic prefix ← عينات IQ

## 5. المستقبل = المرسل بالعكس
يلاقي الـ packet من الـ STF ← يتزامن بالـ LTF ← يشيل الـ CP ← FFT ← equalizer (يشيل أثر القناة) ← demodulation ← de-interleave ← Viterbi (يصلّح الأخطاء) ← descramble ← يقرا SIG ← bytes ← يتأكد من الـ CRC

## 6. احنا عملنا إيه خطوة بخطوة
1. نزلنا الكود من GitHub وثبتنا Vivado 2025.1 (لأن 2022.2 رفض يتحمل)
2. عملنا project لكل بلوك من الـ Tcl script بتاعه للبوردة zc706_fmcs2 (الشريحة xc7z045ffg900-2)
3. السكربتات مكتوبة لـ Linux، فصلحنا أمر bash (get_git_rev.sh) جوه الـ Tcl console
4. شغلنا الـ testbenches: ضفنا ملفات ناقصة، حددنا الـ top module، وشغلنا simulation
5. جبنا license مجانية (evaluation) لبلوك الـ Viterbi من AMD (لحد فبراير 2027)
6. لقينا bug بسبب Vivado 2025 في المستقبل وصلحناه، والمستقبل فك packet صح

## 7. النتايج (6 من 7 testbenches شغالين)
- dot11_tx_tb (المرسل): 18,864 عينة IQ = 943 ميكروثانية. اتأكدنا بسكربت إن الـ STF بيتكرر كل 16 (144/144) والـ LTF كل 64 (64/64) والـ CP صح
- dot11_tb (المستقبل): فك packet 802.11n: MCS 7، طول 14 byte، البيانات 00 01 … 09، و fcs_ok = 1 يعني الـ CRC صح
- adc_intf_tb: البيانات بتعدي من ساعة 40 MHz لساعة 100 MHz صح
- rand_gen_tb: كل القيم من 0 لـ 255 ظهرت ومفيش تكرار
- fifo_sample_delay_tb و mv_avg_tb: شغالين
- dot11_side_ch_tb: مش شغال لأنه قديم (بيستخدم حوالي 15 إشارة مش موجودة في الكود الحالي)

## 8. المشاكل اللي حليناها
- Vivado 2022.2 مش راضي يتحمل (BadRequest) ← استخدمنا 2025.1
- سكربتات Linux بس ← عملنا override في الـ Tcl
- "Module not found" ← ضفنا ملفات mv_avg.v و rand_gen.v
- سكربت adc_intf بيستخدم شريحة UltraScale+ مش متثبتة ← عملناه على Zynq-7000
- الـ Viterbi مقفول (محتاج license) ← جبنا license من AMD، و Vivado على Windows بيقراها من فولدر AppData\Roaming\XilinxLicense
- أهم bug: بعد الترقية لـ 2025، الـ ROM اللي اسمها rot_lut بقى ليها enable pin على البورت التاني، والكود مش موصّله، فالـ equalizer كان بيطلّع أصفار. لقيناه من ملفات الخرج وخليناه Always Enabled

## 9. المشاكل اللي لسه موجودة
- لسه ما عملناش bitstream كامل (محتاج ADI HDL و Vivado 2022.2)
- لسه ما جربناش على البوردة الحقيقية مع الراديو
- 4 بلوكات مفيش ليهم testbench: tx_intf و side_ch و top level بتاع xpu و rx_intf
- dot11_side_ch_tb محتاج يتكتب من جديد
- التصليحات متسجلة في الـ project بس، لو اتعمل من الـ script تاني لازم تتعاد
- الـ testbenches مفيهاش PASS/FAIL تلقائي

## 10. الخطوات الجاية
loopback (خرج المرسل يدخل المستقبل) ← نحط التصليحات في السكربتات ← testbenches جديدة ← bitstream على 2022.2 ← تجربة على البوردة

## 11. الاختصارات
- FPGA = Field-Programmable Gate Array: شريحة تتبرمج تبقى أي دايرة
- SoC = System on Chip: شريحة فيها معالج + FPGA (Zynq)
- PS / PL = Processing System / Programmable Logic: جزء الـ ARM / جزء الـ FPGA
- HDL / RTL = Hardware Description Language / Register Transfer Level: كود Verilog
- IP = Intellectual Property core: بلوك جاهز من AMD
- TB = Testbench: كود بيختبر بلوك
- XSim = Vivado Simulator، Tcl = لغة السكربتات في Vivado
- SDR = Software Defined Radio: راديو معالجته رقمية
- PHY = Physical layer: الطبقة اللي بتبعت الإشارة
- MAC = Medium Access Control: مين يبعت امتى
- OFDM = Orthogonal Frequency Division Multiplexing: البيانات على 64 تردد في نفس الوقت
- IQ = In-phase / Quadrature: كل عينة رقمين
- ADC / DAC = Analog-to-Digital / Digital-to-Analog Converter
- FFT / IFFT = (Inverse) Fast Fourier Transform: تحويل بين الزمن والتردد
- MCS = Modulation and Coding Scheme: درجة السرعة (MCS0 … MCS7)
- STF / LTF = Short / Long Training Field: إشارات معروفة في أول الـ packet للاكتشاف والتزامن
- SIG = Signal field: الهيدر (السرعة والطول)
- CRC / FCS = Cyclic Redundancy Check / Frame Check Sequence: checksum 32 بت
- CP / GI = Cyclic Prefix / Guard Interval: حماية من الانعكاسات
- CSMA/CA = Carrier Sense Multiple Access / Collision Avoidance: اسمع قبل ما تبعت
- ACK = Acknowledgement، SIFS = Short Inter-Frame Space (10–16 µs)
- HT = High Throughput (802.11n)، L- = Legacy (802.11a/g)

## 12. أسئلة متوقعة
- ليه FPGA مش software؟ عشان ميعاد الـ ACK 10–16 µs والـ FPGA بيشتغل بالتوازي
- اتأكدتوا إزاي؟ المرسل: سكربت على الخرج. المستقبل: فك packet وطلع fcs_ok = 1
- إيه أصعب مشكلة؟ bug الـ rot_lut بعد الترقية لـ Vivado 2025
- ليه مش Vivado 2022.2؟ التحميل فشل، والخطة نجيبه من الجامعة
- إيه اللي ناقص؟ bitstream كامل وتجربة على البوردة و testbenches لـ 4 بلوكات
- لو مش عارف: "ده الجزء اللي لسه بندرسه، والخطوة الجاية نعمله testbench"
