extends TestCase
## ساعة اللعبة: الشيفت بخلص بعد ٤ ساعات، وساعات الزحمة بترجّع معامل أقل من ١.

func run() -> Array:
	SaveManager.new_game()
	DayClock.load_config(Data.config)
	eq("shift starts at opening time", DayClock.minute_of_day, 480)
	eq("full shift is 240 minutes", DayClock.shift_minutes, 240)
	eq("no rush at opening", DayClock.spawn_factor(), 1.0)

	DayClock.start_shift()
	truthy("clock is running", DayClock.running, "running")
	eq("minutes left at start", DayClock.minutes_left(), 240)

	# ١٢:٠٠ → جوّه ساعة الزحمة الأولى
	DayClock.advance(240 - 240 + 0)
	DayClock.minute_of_day = 12 * 60
	truthy("noon is rush", DayClock.is_rush(), str(DayClock.spawn_factor()))
	eq("rush factor at noon", DayClock.spawn_factor(), 0.6)

	# ٣ العصر → مفيش زحمة
	DayClock.minute_of_day = 15 * 60
	eq("3pm is not rush", DayClock.spawn_factor(), 1.0)

	# آخر الشيفت بيقف وبيبعت ملخص
	DayClock.start_shift()
	DayClock.minute_of_day = 480 + 238
	DayClock.advance(5)
	truthy("clock stopped at shift end", not DayClock.running, "still running")
	eq("minutes left is zero", DayClock.minutes_left(), 0)

	# نص الساعة بالأرقام العربية واللاحقة الصح
	DayClock.minute_of_day = 8 * 60 + 30
	var morning := DayClock.clock_text()
	truthy("morning text has arabic digits", morning.contains(L.num(8)), morning)
	truthy("morning text is am", morning.contains(L.t("clock_am")), morning)
	DayClock.minute_of_day = 13 * 60 + 5
	var afternoon := DayClock.clock_text()
	truthy("afternoon text is pm", afternoon.contains(L.t("clock_pm")), afternoon)
	return []
