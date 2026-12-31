extends RefCounted

var rng := RandomNumberGenerator.new()

const GREETINGS := [
    "سلام، خوش اومدی به نقش جهان!",
    "درود! امروز میدان خیلی تماشایی شده.",
    "سلام همشهری، دنبال جای خاصی می‌گردی؟",
    "خوش اومدی. اصفهان نصف جهانه!"
]
const LOCAL_KNOWLEDGE := [
    "میدان نقش جهان در دوره صفوی شکل گرفت و چهار بنای مهم اطرافش قرار دارند.",
    "برای دیدن مسجد شیخ لطف‌الله از ضلع شرقی میدان برو؛ گنبدش با کاشی‌کاری فیروزه‌ای شناخته می‌شود.",
    "عمارت عالی‌قاپو در ضلع غربی میدان است و ایوانش رو به میدان باز می‌شود.",
    "مسجد امام در ضلع جنوبی میدان قرار دارد و ورودی آن با محور میدان هم‌راستا نیست.",
    "سردر قیصریه در ضلع شمالی میدان، ورودی بازار بزرگ اصفهان است."
]
const FAREWELLS := [
    "به سلامت! از قدم‌زدن در شهر لذت ببر.",
    "روزت خوش، دوباره همدیگه رو می‌بینیم.",
    "خدا نگهدار، مراقب خودت باش."
]
const SMALL_TALK := [
    "این روزها عصرهای میدان خیلی دلنشین است.",
    "به نظرم باید کمی آرام‌تر قدم بزنیم و به کاشی‌کاری‌ها نگاه کنیم.",
    "اینجا هر طرفش یک قصه قدیمی دارد.",
    "وقتی هوا خنک می‌شود، پیاده‌روی در این اطراف لذت‌بخش‌تر است.",
    "بازار نزدیک میدان پر از کارگاه‌ها و مغازه‌های قدیمی است."
]


func _init(seed_value: int = 0) -> void:
    rng.randomize()
    if seed_value != 0:
        rng.seed = seed_value


func answer(message: String, mood: String, personality: String) -> String:
    var text := message.strip_edges().to_lower()
    if text.contains("سلام") or text.contains("درود") or text.contains("hello"):
        return GREETINGS[rng.randi_range(0, GREETINGS.size() - 1)]
    if text.contains("خداحافظ") or text.contains("فعلا") or text.contains("خدانگهدار"):
        return FAREWELLS[rng.randi_range(0, FAREWELLS.size() - 1)]
    if text.contains("نقش") or text.contains("میدان") or text.contains("کجا") or text.contains("مسجد") or text.contains("عالی"):
        return LOCAL_KNOWLEDGE[rng.randi_range(0, LOCAL_KNOWLEDGE.size() - 1)]
    if text.contains("خوبی") or text.contains("حالت") or text.contains("چه خبر"):
        if mood == "happy":
            return "ممنون، امروز حالم عالیه. تو چطوری؟"
        return "خوبم، ممنون که پرسیدی. تو از گردش در اصفهان لذت می‌بری؟"
    if personality == "curious":
        return "جالبه! بیشتر برام تعریف کن. چه چیزی در این شهر توجهت رو جلب کرد؟"
    if personality == "friendly":
        return SMALL_TALK[rng.randi_range(0, SMALL_TALK.size() - 1)]
    if personality == "proud":
        return "اصفهان برای معماری، پل‌ها و هنر کاشی‌کاری‌اش در جهان شناخته شده است."
    return "حرفت رو شنیدم. دوست داری درباره تاریخ و محله‌های اصفهان بیشتر بدونی؟"


func ambient_line(personality: String) -> String:
    if personality == "proud":
        return LOCAL_KNOWLEDGE[rng.randi_range(0, LOCAL_KNOWLEDGE.size() - 1)]
    return SMALL_TALK[rng.randi_range(0, SMALL_TALK.size() - 1)]
