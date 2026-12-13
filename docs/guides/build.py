#!/usr/bin/env python3
"""검색으로 들어오는 길: "○○ 하는 법" 글을 페이지로 만든다.

사람들은 앱 이름이 아니라 문제를 검색한다("아이폰 자주 쓰는 문구 저장"). 그 말이 제목인 글이
웹에 있어야 구글 · 네이버 · AI 답변에 걸린다. 글의 원본은 이 파일의 GUIDES 이고, 돌리면
docs/guides/<언어>/<slug>.html · docs/guides/index.html · docs/sitemap.xml 이 만들어진다.

    python3 docs/guides/build.py

쓰는 법
 - 제목은 사람이 검색창에 치는 말 그대로. 첫 문단(answer)은 그 질문의 답을 두세 문장으로.
 - 기본 기능으로 되는 방법을 먼저 정직하게 적는다. 그다음에 앱이 필요한 경우를 적는다.
 - 앱에 없는 기능은 적지 않는다(APPSTORE.md 의 설명이 기준).
 - 스토어 링크에는 pt · ct 가 붙어, 어느 글이 사람을 데려왔는지 App Store Connect 캠페인에 뜬다.
"""
import html
import json
from datetime import date
from pathlib import Path

SITE = "https://m1zz.github.io/ClipKeyboard"
APP_ID = "1543660502"
PROVIDER = "121139664"
ROOT = Path(__file__).resolve().parent
TODAY = date.today().isoformat()

UI = {
    "ko": {"app": "클립키보드", "get": "App Store에서 받기", "home": f"{SITE}/ko/", "guide": f"{SITE}/ko/tutorial.html",
           "more": "다른 글", "faq": "자주 묻는 것", "tutorial": "사용 가이드", "all": "클립키보드 사용 팁",
           "free": "단축어를 100번 넣을 때까지 모든 기능이 무료입니다.", "steps": "순서"},
    "en": {"app": "ClipKeyboard", "get": "Get it on the App Store", "home": f"{SITE}/", "guide": f"{SITE}/en/tutorial.html",
           "more": "More guides", "faq": "Common questions", "tutorial": "User guide", "all": "ClipKeyboard tips",
           "free": "Every feature is free until you have inserted 100 snippets.", "steps": "Steps"},
}

# 글 하나 = slug 하나. 언어마다 같은 slug 를 쓴다(hreflang 으로 서로 잇는다).
# sections: (제목, [문단 또는 ("ol", [단계…])])
GUIDES = [
    {
        "slug": "save-frequent-text-iphone",
        "ko": {
            "title": "아이폰에서 자주 쓰는 문구 저장하고 탭 한 번에 넣는 법",
            "description": "계좌번호, 주소, 인사말처럼 매번 치는 문구를 아이폰에 저장해 두고 어느 앱에서나 바로 넣는 두 가지 방법. 기본 기능 텍스트 대치와 키보드 앱의 차이까지.",
            "answer": "방법은 두 가지입니다. 짧은 문구 몇 개라면 아이폰 기본 기능인 텍스트 대치로 충분합니다. 문구가 많거나 길거나 여러 줄이면, 저장한 문구를 키보드에 늘어놓고 탭 한 번으로 넣는 키보드 앱이 편합니다.",
            "sections": [
                ("방법 1. 기본 기능: 텍스트 대치", [
                    "앱을 깔지 않아도 됩니다. 짧은 약어를 치면 저장해 둔 문구로 바뀝니다.",
                    ("ol", ["설정을 열고 일반, 키보드, 텍스트 대치로 들어갑니다.",
                            "오른쪽 위의 + 를 누릅니다.",
                            "문구에 넣고 싶은 글을, 단축키에 짧은 약어를 적습니다. 예: 문구는 집 주소, 단축키는 ㅈㅈ.",
                            "저장한 뒤 아무 입력칸에서 약어를 치면 키보드 위에 문구가 뜹니다. 누르거나 스페이스를 치면 바뀝니다."]),
                    "아쉬운 점도 있습니다. 약어를 외워야 하고, 여러 줄 문구는 넣기 번거롭고, 항목이 수십 개로 늘면 무엇을 저장했는지 찾기 어렵습니다.",
                ]),
                ("방법 2. 키보드에 문구를 늘어놓고 탭하기", [
                    "클립키보드는 저장한 문구가 키보드에 그대로 보이는 앱입니다. 외울 것이 없고, 보이는 것을 누르면 입력칸에 들어갑니다.",
                    ("ol", ["클립키보드를 열고 + 로 단축어를 만듭니다. 이름과 넣을 내용을 적으면 끝입니다.",
                            "설정, 일반, 키보드, 키보드, 새로운 키보드 추가에서 클립키보드를 고릅니다.",
                            "글자를 치는 곳에서 지구본 키를 눌러 클립키보드로 바꿉니다.",
                            "저장해 둔 단축어를 한 번 누르면 그 내용이 들어갑니다."]),
                    "넣고 나면 쓰던 키보드로 알아서 돌아갑니다. 이 동작은 끌 수 있습니다.",
                ]),
                ("어느 쪽이 맞을까", [
                    "저장할 문구가 다섯 개 안쪽이고 모두 한 줄이면 텍스트 대치로 시작하세요. 돈도 앱도 들지 않습니다.",
                    "고객 응대 답변, 메일 첫인사, 계좌와 주소처럼 종류가 많거나 여러 줄이면 키보드 앱이 빠릅니다. 매번 달라지는 자리만 빈칸으로 두는 템플릿도 쓸 수 있습니다.",
                ]),
            ],
            "faq": [
                ("무료로 쓸 수 있나요?", "클립키보드는 단축어를 100번 넣을 때까지 모든 기능이 무료입니다. 그 뒤에도 만들어 둔 것은 그대로 쓰고, 무료 한도는 새로 만드는 것에만 적용됩니다."),
                ("저장한 내용은 어디에 남나요?", "이 기기에만 저장됩니다. iCloud 백업을 켜면 본인의 iCloud에 저장됩니다. 단축어 내용은 수집하지 않습니다."),
                ("카카오톡이나 메일에서도 되나요?", "글자를 칠 수 있는 곳이면 됩니다. 키보드를 클립키보드로 바꾸고 누르면 입력칸에 들어갑니다."),
            ],
        },
        "en": {
            "title": "How to save frequently used text on iPhone and paste it with one tap",
            "description": "Two ways to stop retyping the same address, bank details or greeting on iPhone: the built-in Text Replacement feature, and a keyboard that shows your saved snippets.",
            "answer": "There are two ways. For a handful of short phrases, the built-in Text Replacement feature is enough. If you have many snippets, long ones, or ones with several lines, a snippet keyboard that shows them all and inserts one with a tap is faster.",
            "sections": [
                ("Option 1. Built in: Text Replacement", [
                    "No app needed. You type a short abbreviation and iOS swaps in the full phrase.",
                    ("ol", ["Open Settings, then General, Keyboard, Text Replacement.",
                            "Tap + in the top right.",
                            "Put the full text in Phrase and a short abbreviation in Shortcut. For example, your home address as the phrase and addr as the shortcut.",
                            "Save. Type the shortcut in any text field and the phrase appears above the keyboard. Tap it or press space."]),
                    "The limits: you have to remember each abbreviation, multi-line text is awkward to enter, and once you have dozens of entries it gets hard to recall what you saved.",
                ]),
                ("Option 2. A keyboard that shows your snippets", [
                    "ClipKeyboard puts your saved text on the keyboard itself. Nothing to memorise: you see it, you tap it, it is typed.",
                    ("ol", ["Open ClipKeyboard and tap + to create a snippet. Give it a name and the text to insert.",
                            "Go to Settings, General, Keyboard, Keyboards, Add New Keyboard and choose ClipKeyboard.",
                            "Wherever you type, press the globe key to switch to ClipKeyboard.",
                            "Tap a snippet once and its text goes into the field."]),
                    "After inserting, it switches back to the keyboard you were using. You can turn that off.",
                ]),
                ("Which one should you use", [
                    "If you have fewer than five phrases and they are all one line, start with Text Replacement. It costs nothing and needs no app.",
                    "If you have support replies, email openers, bank details and addresses, or anything with several lines, a snippet keyboard is quicker. You can also leave blanks in a template and fill them in each time.",
                ]),
            ],
            "faq": [
                ("Is it free?", "In ClipKeyboard every feature is free until you have inserted 100 snippets. After that, everything you already made keeps working and the free limit only applies to creating new ones."),
                ("Where is my text stored?", "On your device only. If you turn on iCloud backup it is stored in your own iCloud. Snippet content is not collected."),
                ("Does it work in Messages, Mail and other apps?", "Anywhere you can type. Switch the keyboard to ClipKeyboard and tap."),
            ],
        },
    },
    {
        "slug": "text-replacement-alternative",
        "ko": {
            "title": "아이폰 텍스트 대치가 불편할 때: 약어를 외우지 않고 문구 넣는 법",
            "description": "텍스트 대치는 약어를 외워야 하고 여러 줄이 어렵습니다. 저장한 문구를 눈으로 보고 누르는 키보드 방식으로 바꾸는 법과 두 방식의 차이.",
            "answer": "텍스트 대치가 불편해지는 때는 대개 세 가지입니다. 약어가 기억나지 않을 때, 문구가 여러 줄일 때, 저장한 것이 너무 많을 때입니다. 이럴 때는 저장한 문구가 키보드에 그대로 보이는 방식이 낫습니다.",
            "sections": [
                ("텍스트 대치가 잘 맞는 경우", [
                    "이메일 주소, 전화번호처럼 짧고 자주 쓰는 것 몇 개. 약어가 몇 개 안 되면 손이 먼저 기억합니다. 이 경우는 바꿀 이유가 없습니다.",
                ]),
                ("불편해지는 경우", [
                    ("ol", ["약어가 스무 개를 넘으면 무엇을 어떤 약어로 저장했는지 잊습니다.",
                            "인사말, 안내문처럼 여러 줄인 문구는 넣고 고치기 번거롭습니다.",
                            "날짜나 이름처럼 매번 달라지는 자리가 있으면 넣은 뒤 다시 고쳐야 합니다.",
                            "여권번호, 카드번호처럼 남이 보면 안 되는 것은 약어만 치면 누구나 볼 수 있습니다."]),
                ]),
                ("보고 누르는 방식으로 바꾸기", [
                    "클립키보드는 저장한 것을 키보드에 늘어놓습니다. 이름을 보고 누르면 내용이 들어갑니다.",
                    ("ol", ["클립키보드에서 + 로 단축어를 만듭니다.",
                            "설정, 일반, 키보드, 키보드, 새로운 키보드 추가에서 클립키보드를 켭니다.",
                            "입력칸에서 지구본 키로 클립키보드로 바꾸고 단축어를 누릅니다."]),
                    "매번 달라지는 자리는 템플릿의 빈칸으로 남겨 두고 쓸 때 골라 채웁니다. 여권번호나 카드번호는 보안 단축어로 만들어 Face ID로 잠글 수 있습니다.",
                ]),
                ("둘을 같이 쓰기", [
                    "하나만 골라야 하는 것은 아닙니다. 이메일 주소 같은 짧은 것은 텍스트 대치에 두고, 길거나 많거나 민감한 것은 키보드에 두면 됩니다.",
                ]),
            ],
            "faq": [
                ("쓰던 키보드를 버려야 하나요?", "아닙니다. 단축어를 넣고 나면 쓰던 키보드로 알아서 돌아갑니다. 클립키보드로 글자를 칠 수도 있습니다."),
                ("텍스트 대치에 있던 것을 옮길 수 있나요?", "자동으로 옮겨 주는 기능은 없습니다. 자주 쓰는 것부터 하나씩 단축어로 만드는 것을 권합니다."),
                ("무료인가요?", "단축어를 100번 넣을 때까지 모든 기능이 무료입니다."),
            ],
        },
        "en": {
            "title": "iPhone Text Replacement alternative: insert snippets without memorising shortcuts",
            "description": "Text Replacement makes you remember abbreviations and struggles with multi-line text. Here is when to keep it and when a see-and-tap snippet keyboard works better.",
            "answer": "Text Replacement usually gets frustrating in three situations: you cannot remember the abbreviation, the text has several lines, or you have saved too many entries. In those cases a keyboard that shows your saved text and inserts it with a tap works better.",
            "sections": [
                ("When Text Replacement is the right tool", [
                    "A few short things you type constantly, like an email address or phone number. With only a handful of abbreviations your fingers remember them. There is no reason to switch.",
                ]),
                ("When it starts to hurt", [
                    ("ol", ["Past twenty or so entries, you forget which abbreviation maps to what.",
                            "Multi-line text such as greetings or notices is awkward to enter and edit.",
                            "If part of the text changes each time, like a date or a name, you have to fix it after inserting.",
                            "Private details such as a passport or card number can be revealed by anyone who types the abbreviation."]),
                ]),
                ("Switching to see and tap", [
                    "ClipKeyboard lays your saved text out on the keyboard. You read the name, tap it, and the text is typed.",
                    ("ol", ["Create a snippet in ClipKeyboard with +.",
                            "Turn the keyboard on in Settings, General, Keyboard, Keyboards, Add New Keyboard.",
                            "In any text field, press the globe key to switch to ClipKeyboard and tap the snippet."]),
                    "Leave the changing parts as blanks in a template and fill them in when you use it. Passport or card numbers can be made secure snippets locked with Face ID.",
                ]),
                ("Using both", [
                    "You do not have to choose. Keep short things like your email in Text Replacement, and put the long, numerous or sensitive ones on the keyboard.",
                ]),
            ],
            "faq": [
                ("Do I have to give up my usual keyboard?", "No. After you insert a snippet it switches back to the keyboard you were using. You can also type with ClipKeyboard itself."),
                ("Can I import my Text Replacement entries?", "There is no automatic import. Start by recreating the few you use most."),
                ("Is it free?", "Every feature is free until you have inserted 100 snippets."),
            ],
        },
    },
    {
        "slug": "bank-account-address-quick-entry",
        "ko": {
            "title": "아이폰에서 계좌번호 · 주소를 매번 치지 않고 바로 넣는 법",
            "description": "모임 회비 받을 계좌, 택배 받을 주소를 카카오톡이나 메시지에 탭 한 번으로 넣는 방법. 여러 계좌를 구분해 두는 법과 민감한 번호를 잠그는 법.",
            "answer": "계좌번호와 주소는 한 번 저장해 두고 키보드에서 눌러 넣는 것이 가장 빠릅니다. 은행 앱을 열어 복사해 올 필요가 없고, 숫자를 잘못 칠 일도 없습니다.",
            "sections": [
                ("한 번 저장해 두기", [
                    ("ol", ["클립키보드를 열고 + 로 단축어를 만듭니다.",
                            "이름은 알아보기 쉽게, 예를 들어 모임 통장이라고 적습니다.",
                            "내용에는 은행 이름, 계좌번호, 예금주를 받는 사람이 그대로 쓸 수 있게 적습니다.",
                            "주소도 같은 방법으로 집, 회사를 따로 만듭니다."]),
                ]),
                ("대화창에서 넣기", [
                    ("ol", ["설정, 일반, 키보드, 키보드, 새로운 키보드 추가에서 클립키보드를 켭니다. 처음 한 번만 하면 됩니다.",
                            "카카오톡이나 메시지 입력칸에서 지구본 키로 클립키보드로 바꿉니다.",
                            "모임 통장을 누르면 계좌번호가 입력칸에 들어갑니다."]),
                ]),
                ("계좌나 주소가 여러 개일 때", [
                    "스택에 값 여러 개를 한 자리에 담아 두면, 화살표로 바꾸거나 순서대로 넣을 수 있습니다. 생활비 통장과 모임 통장처럼 비슷한 것을 한데 묶을 때 좋습니다.",
                    "금액이나 날짜처럼 매번 달라지는 부분은 템플릿의 빈칸으로 남겨 두고 쓸 때 채웁니다.",
                ]),
                ("남이 보면 안 되는 번호", [
                    "여권번호나 카드번호는 보안 단축어로 만드세요. Face ID로 잠겨 있다가 필요할 때만 열립니다.",
                ]),
                ("앱 없이 하려면", [
                    "아이폰 기본 기능인 텍스트 대치로도 됩니다. 설정, 일반, 키보드, 텍스트 대치에서 문구에 계좌번호를, 단축키에 약어를 넣어 두면 약어를 칠 때 바뀝니다. 계좌가 한두 개라면 이것으로 충분합니다.",
                ]),
            ],
            "faq": [
                ("계좌번호를 저장해도 안전한가요?", "내용은 이 기기에만 저장되고 수집되지 않습니다. iCloud 백업을 켜면 본인의 iCloud에 저장됩니다. 더 민감한 번호는 보안 단축어로 잠글 수 있습니다."),
                ("상대방도 앱이 있어야 하나요?", "아닙니다. 내 키보드에서 글자로 넣는 것이라 상대방은 평범한 메시지로 받습니다."),
                ("무료인가요?", "단축어를 100번 넣을 때까지 모든 기능이 무료입니다."),
            ],
        },
        "en": {
            "title": "Stop retyping your address and bank details on iPhone",
            "description": "Save your address, bank details and other things you send often, then insert them into Messages or any app with one tap. Includes how to lock sensitive numbers.",
            "answer": "Save your address and bank details once, then insert them from the keyboard. You do not need to open your banking app to copy them, and you cannot mistype a digit.",
            "sections": [
                ("Save it once", [
                    ("ol", ["Open ClipKeyboard and create a snippet with +.",
                            "Give it a name you will recognise, such as Shared account.",
                            "In the text, write the bank name, account number and account holder the way the other person needs them.",
                            "Do the same for addresses, with separate snippets for home and work."]),
                ]),
                ("Insert it in a conversation", [
                    ("ol", ["Turn the keyboard on in Settings, General, Keyboard, Keyboards, Add New Keyboard. You only do this once.",
                            "In Messages or any chat app, press the globe key to switch to ClipKeyboard.",
                            "Tap the snippet and the details are typed into the field."]),
                ]),
                ("If you have several accounts or addresses", [
                    "A stack holds several values in one place. Switch between them with the arrows or insert them in order. It is handy for grouping similar things.",
                    "For parts that change each time, such as an amount or a date, leave a blank in a template and fill it in when you use it.",
                ]),
                ("Numbers nobody else should see", [
                    "Make passport or card numbers secure snippets. They stay locked with Face ID and open only when you need them.",
                ]),
                ("Without an app", [
                    "The built-in Text Replacement feature also works. In Settings, General, Keyboard, Text Replacement, put the details in Phrase and an abbreviation in Shortcut. If you only have one or two things to save, that is enough.",
                ]),
            ],
            "faq": [
                ("Is it safe to save bank details?", "Content is stored on your device only and is not collected. If you turn on iCloud backup it is stored in your own iCloud. More sensitive numbers can be locked as secure snippets."),
                ("Does the other person need the app?", "No. It types plain text from your keyboard, so they receive an ordinary message."),
                ("Is it free?", "Every feature is free until you have inserted 100 snippets."),
            ],
        },
    },
]

# 스페인어(중남미). 유입의 차례는 영어, 그다음 스페인어다(사용자, 2026-12-13).
UI["es"] = {"app": "ClipKeyboard", "get": "Descargar en el App Store", "home": f"{SITE}/es/", "guide": f"{SITE}/es/tutorial.html",
            "more": "Más guías", "faq": "Preguntas frecuentes", "tutorial": "Guía de uso", "all": "Consejos de ClipKeyboard",
            "free": "Todo es gratis durante tus primeras 100 inserciones.", "steps": "Pasos"}
# 목록과 사이트맵의 차례: 영어, 스페인어, 한국어.
UI = {lang: UI[lang] for lang in ("en", "es", "ko")}

ES = {
    "save-frequent-text-iphone": {
        "title": "Cómo guardar textos que usas seguido en iPhone y pegarlos con un toque",
        "description": "Dos formas de dejar de escribir la misma dirección, CLABE o saludo en iPhone: la función integrada Reemplazo de texto y un teclado que muestra tus frases guardadas.",
        "answer": "Hay dos formas. Si son pocas frases cortas, basta con Reemplazo de texto, que ya viene en el iPhone. Si tienes muchas frases, son largas o tienen varias líneas, es más rápido un teclado que las muestra todas y escribe la que tocas.",
        "sections": [
            ("Opción 1. Integrada: Reemplazo de texto", [
                "No necesitas instalar nada. Escribes una abreviatura y iOS la cambia por la frase completa.",
                ("ol", ["Abre Configuración y entra a General, Teclado, Reemplazo de texto.",
                        "Toca + arriba a la derecha.",
                        "Escribe el texto completo en Frase y una abreviatura en Función rápida. Por ejemplo, tu dirección como frase y dir como abreviatura.",
                        "Guarda. Al escribir la abreviatura en cualquier campo, la frase aparece sobre el teclado. Tócala o presiona espacio."]),
                "Sus límites: tienes que recordar cada abreviatura, el texto de varias líneas es incómodo de escribir y, cuando ya son decenas, cuesta recordar qué guardaste.",
            ]),
            ("Opción 2. Un teclado que muestra tus frases", [
                "ClipKeyboard pone tus textos guardados en el teclado. No hay nada que memorizar: los ves, tocas uno y se escribe.",
                ("ol", ["Abre ClipKeyboard y toca + para crear una frase. Ponle un nombre y el texto que quieres insertar.",
                        "Ve a Configuración, General, Teclado, Teclados, Agregar nuevo teclado y elige ClipKeyboard.",
                        "Donde vayas a escribir, presiona la tecla del globo para cambiar a ClipKeyboard.",
                        "Toca una frase una vez y su texto entra en el campo."]),
                "Después de insertar, regresa al teclado que estabas usando. Puedes desactivarlo.",
            ]),
            ("Cuál te conviene", [
                "Si tienes menos de cinco frases y todas son de una línea, empieza con Reemplazo de texto. No cuesta nada y no requiere ninguna app.",
                "Si tienes respuestas para clientes, inicios de correo, datos bancarios y direcciones, o textos de varias líneas, un teclado de frases es más rápido. También puedes dejar campos por llenar en una plantilla y completarlos cada vez.",
            ]),
        ],
        "faq": [
            ("¿Es gratis?", "En ClipKeyboard todo es gratis durante tus primeras 100 inserciones. Después, lo que ya creaste sigue funcionando igual y el límite gratuito solo aplica a lo nuevo que crees."),
            ("¿Dónde se guarda mi texto?", "Solo en tu dispositivo. Si activas el respaldo en iCloud, se guarda en tu propio iCloud. No se recopila el contenido de tus frases."),
            ("¿Funciona en WhatsApp, Mail y otras apps?", "En cualquier lugar donde puedas escribir. Cambia el teclado a ClipKeyboard y toca."),
        ],
    },
    "text-replacement-alternative": {
        "title": "Alternativa a Reemplazo de texto en iPhone: inserta frases sin memorizar abreviaturas",
        "description": "Reemplazo de texto te obliga a recordar abreviaturas y batalla con textos de varias líneas. Cuándo conviene conservarlo y cuándo funciona mejor un teclado de ver y tocar.",
        "answer": "Reemplazo de texto suele volverse incómodo en tres casos: no recuerdas la abreviatura, el texto tiene varias líneas o ya guardaste demasiadas entradas. En esos casos funciona mejor un teclado que muestra tus textos guardados y los inserta con un toque.",
        "sections": [
            ("Cuándo Reemplazo de texto es suficiente", [
                "Unas pocas cosas cortas que escribes todo el tiempo, como tu correo o tu teléfono. Con pocas abreviaturas, tus dedos las recuerdan. No hay razón para cambiar.",
            ]),
            ("Cuándo empieza a estorbar", [
                ("ol", ["Con más de veinte entradas, olvidas qué abreviatura corresponde a qué.",
                        "Los textos de varias líneas, como saludos o avisos, son incómodos de escribir y editar.",
                        "Si una parte cambia cada vez, como una fecha o un nombre, tienes que corregirla después de insertar.",
                        "Datos privados como el pasaporte o la tarjeta quedan a la vista de cualquiera que escriba la abreviatura."]),
            ]),
            ("Cambiar a ver y tocar", [
                "ClipKeyboard acomoda tus textos guardados en el teclado. Lees el nombre, lo tocas y el texto se escribe.",
                ("ol", ["Crea una frase en ClipKeyboard con +.",
                        "Activa el teclado en Configuración, General, Teclado, Teclados, Agregar nuevo teclado.",
                        "En cualquier campo de texto, presiona la tecla del globo para cambiar a ClipKeyboard y toca la frase."]),
                "Deja las partes que cambian como campos por llenar en una plantilla y complétalas al usarla. El pasaporte o la tarjeta pueden ser frases seguras protegidas con Face ID.",
            ]),
            ("Usar los dos", [
                "No tienes que elegir. Deja lo corto, como tu correo, en Reemplazo de texto, y pon en el teclado lo largo, lo numeroso o lo delicado.",
            ]),
        ],
        "faq": [
            ("¿Tengo que dejar mi teclado de siempre?", "No. Después de insertar una frase regresa al teclado que estabas usando. También puedes escribir con el propio ClipKeyboard."),
            ("¿Puedo importar mis entradas de Reemplazo de texto?", "No hay importación automática. Empieza por recrear las pocas que más usas."),
            ("¿Es gratis?", "Todo es gratis durante tus primeras 100 inserciones."),
        ],
    },
    "bank-account-address-quick-entry": {
        "title": "Deja de escribir tu dirección y tus datos bancarios en iPhone",
        "description": "Guarda tu dirección, tu CLABE y lo que envías seguido, e insértalo en WhatsApp o en cualquier app con un toque. Incluye cómo proteger los números delicados.",
        "answer": "Guarda una vez tu dirección y tus datos bancarios, y después insértalos desde el teclado. No tienes que abrir la app del banco para copiarlos y no puedes equivocarte en un dígito.",
        "sections": [
            ("Guárdalo una vez", [
                ("ol", ["Abre ClipKeyboard y crea una frase con +.",
                        "Ponle un nombre que reconozcas, por ejemplo Cuenta compartida.",
                        "En el texto, escribe el banco, la CLABE o el número de cuenta y el titular tal como la otra persona los necesita.",
                        "Haz lo mismo con las direcciones, con frases separadas para casa y trabajo."]),
            ]),
            ("Insértalo en una conversación", [
                ("ol", ["Activa el teclado en Configuración, General, Teclado, Teclados, Agregar nuevo teclado. Solo se hace una vez.",
                        "En WhatsApp o Mensajes, presiona la tecla del globo para cambiar a ClipKeyboard.",
                        "Toca la frase y los datos se escriben en el campo."]),
            ]),
            ("Si tienes varias cuentas o direcciones", [
                "Una pila junta varios valores en un solo lugar. Cambia entre ellos con la flecha o envíalos en orden. Sirve para agrupar cosas parecidas.",
                "Para las partes que cambian cada vez, como un monto o una fecha, deja un campo por llenar en una plantilla y complétalo al usarla.",
            ]),
            ("Números que nadie más debe ver", [
                "Convierte tu pasaporte o tu tarjeta en frases seguras. Quedan protegidas con Face ID y se abren solo cuando las necesitas.",
            ]),
            ("Sin instalar una app", [
                "También sirve la función integrada Reemplazo de texto. En Configuración, General, Teclado, Reemplazo de texto, pon los datos en Frase y una abreviatura en Función rápida. Si solo tienes una o dos cosas que guardar, con eso alcanza.",
            ]),
        ],
        "faq": [
            ("¿Es seguro guardar datos bancarios?", "El contenido se guarda solo en tu dispositivo y no se recopila. Si activas el respaldo en iCloud, se guarda en tu propio iCloud. Los números más delicados pueden protegerse como frases seguras."),
            ("¿La otra persona necesita la app?", "No. Se escribe texto normal desde tu teclado, así que recibe un mensaje común."),
            ("¿Es gratis?", "Todo es gratis durante tus primeras 100 inserciones."),
        ],
    },
}
for _guide in GUIDES:
    _guide["es"] = ES[_guide["slug"]]


CSS = """
:root{color-scheme:light dark;--fg:#1d1d1f;--mute:#6e6e73;--bg:#fff;--card:#f5f5f7;--line:#d2d2d7;--tint:#007aff}
@media(prefers-color-scheme:dark){:root{--fg:#f5f5f7;--mute:#a1a1a6;--bg:#0a0d0f;--card:#1c1c1e;--line:#38383a;--tint:#0a84ff}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.7 -apple-system,BlinkMacSystemFont,"Apple SD Gothic Neo","Segoe UI",sans-serif;-webkit-text-size-adjust:100%}
main{max-width:720px;margin:0 auto;padding:28px 20px 64px}
nav.top{display:flex;align-items:center;gap:10px;font-weight:600}
nav.top img{width:32px;height:32px;border-radius:7px}
nav.top a{color:inherit;text-decoration:none}
h1{font-size:30px;line-height:1.3;margin:28px 0 14px;letter-spacing:-.01em}
h2{font-size:22px;line-height:1.35;margin:40px 0 10px}
h3{font-size:18px;margin:22px 0 4px}
p{margin:10px 0}
.answer{background:var(--card);border-radius:14px;padding:16px 18px;font-size:18px}
ol{padding-left:22px}li{margin:6px 0}
a{color:var(--tint)}
.cta{display:block;margin:32px 0;padding:18px;border-radius:14px;background:var(--card)}
.cta a.button{display:inline-block;margin-top:10px;padding:11px 20px;border-radius:999px;background:var(--tint);color:#fff;text-decoration:none;font-weight:600}
.cta p{margin:0;color:var(--mute)}
ul.more{list-style:none;padding:0}ul.more li{margin:10px 0}
footer{margin-top:48px;padding-top:16px;border-top:1px solid var(--line);color:var(--mute);font-size:15px}
"""


def store_link(lang, slug):
    # 어느 글에서 왔는지 App Store Connect 캠페인에 뜨게.
    # ct 는 40자까지.
    return f"https://apps.apple.com/app/id{APP_ID}?pt={PROVIDER}&ct={f'web-{lang}-{slug}'[:40]}&mt=8"


def url(lang, slug):
    return f"{SITE}/guides/{lang}/{slug}.html"


def body(blocks):
    out = []
    for block in blocks:
        if isinstance(block, tuple):
            out.append("<ol>" + "".join(f"<li>{html.escape(step)}</li>" for step in block[1]) + "</ol>")
        else:
            out.append(f"<p>{html.escape(block)}</p>")
    return "\n".join(out)


def page(guide, lang):
    text, ui, slug = guide[lang], UI[lang], guide["slug"]
    steps = next((b[1] for _, blocks in text["sections"] for b in blocks if isinstance(b, tuple)), [])
    structured = [
        {"@context": "https://schema.org", "@type": "Article", "headline": text["title"],
         "description": text["description"], "inLanguage": lang, "dateModified": TODAY,
         "mainEntityOfPage": url(lang, slug), "author": {"@type": "Person", "name": "Leeo"}},
        {"@context": "https://schema.org", "@type": "FAQPage", "mainEntity": [
            {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in text["faq"]]},
        {"@context": "https://schema.org", "@type": "HowTo", "name": text["title"], "inLanguage": lang,
         "step": [{"@type": "HowToStep", "position": i + 1, "text": s} for i, s in enumerate(steps)]},
    ]
    alternates = "\n".join(
        f'  <link rel="alternate" hreflang="{other}" href="{url(other, slug)}">' for other in UI if other in guide)
    sections = "\n".join(f"<h2>{html.escape(title)}</h2>\n{body(blocks)}" for title, blocks in text["sections"])
    faq = "\n".join(f"<h3>{html.escape(q)}</h3>\n<p>{html.escape(a)}</p>" for q, a in text["faq"])
    more = "\n".join(
        f'<li><a href="{other["slug"]}.html">{html.escape(other[lang]["title"])}</a></li>'
        for other in GUIDES if other["slug"] != slug and lang in other)
    link = html.escape(store_link(lang, slug))
    title, description = html.escape(text["title"]), html.escape(text["description"])
    return f"""<!doctype html>
<html lang="{lang}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{title}</title>
  <meta name="description" content="{description}">
  <meta name="apple-itunes-app" content="app-id={APP_ID}">
  <link rel="canonical" href="{url(lang, slug)}">
{alternates}
  <link rel="alternate" hreflang="x-default" href="{url('en', slug)}">
  <meta property="og:type" content="article">
  <meta property="og:title" content="{title}">
  <meta property="og:description" content="{description}">
  <meta property="og:url" content="{url(lang, slug)}">
  <meta property="og:image" content="{SITE}/app-icon.png">
  <link rel="icon" href="../../favicon.png">
  <link rel="stylesheet" href="../guide.css">
  <script type="application/ld+json">{json.dumps(structured, ensure_ascii=False)}</script>
</head>
<body>
<main>
  <nav class="top"><img src="../../app-icon.png" alt=""><a href="{ui['home']}">{ui['app']}</a></nav>
  <article>
    <h1>{title}</h1>
    <p class="answer">{html.escape(text['answer'])}</p>
{sections}
    <div class="cta">
      <p>{html.escape(ui['free'])}</p>
      <a class="button" href="{link}">{ui['get']}</a>
    </div>
    <h2>{ui['faq']}</h2>
{faq}
  </article>
  <h2>{ui['more']}</h2>
  <ul class="more">
{more}
    <li><a href="{ui['guide']}">{ui['tutorial']}</a></li>
  </ul>
  <footer>{ui['app']} · <a href="{ui['home']}">{ui['home'].replace('https://', '')}</a></footer>
</main>
</body>
</html>
"""


def index():
    groups = "\n".join(
        f"<h2>{UI[lang]['all']}</h2>\n<ul class=\"more\">\n" + "\n".join(
            f'<li><a href="{lang}/{g["slug"]}.html">{html.escape(g[lang]["title"])}</a></li>' for g in GUIDES if lang in g)
        + "\n</ul>" for lang in UI)
    return f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>ClipKeyboard guides</title>
  <meta name="description" content="Short how-to guides for saving and inserting frequently used text on iPhone.">
  <link rel="canonical" href="{SITE}/guides/">
  <link rel="icon" href="../favicon.png">
  <link rel="stylesheet" href="guide.css">
</head>
<body>
<main>
  <nav class="top"><img src="../app-icon.png" alt=""><a href="{SITE}/">ClipKeyboard</a></nav>
{groups}
</main>
</body>
</html>
"""


def sitemap():
    # 소개 · 가이드(언어 폴더가 있는 것 전부)와 이 글들. 구글 서치 콘솔 · 네이버 서치어드바이저에 이 주소를 낸다.
    docs = ROOT.parent
    urls = [f"{SITE}/", f"{SITE}/tutorial.html", f"{SITE}/guides/"]
    for folder in sorted(p for p in docs.iterdir() if (p / "index.html").exists() and p.name not in ("guides", "en")):
        urls.append(f"{SITE}/{folder.name}/")
        if (folder / "tutorial.html").exists():
            urls.append(f"{SITE}/{folder.name}/tutorial.html")
    urls += [url(lang, g["slug"]) for g in GUIDES for lang in UI if lang in g]
    rows = "\n".join(f"  <url><loc>{u}</loc><lastmod>{TODAY}</lastmod></url>" for u in urls)
    return f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n{rows}\n</urlset>\n'


def main():
    (ROOT / "guide.css").write_text(CSS.strip() + "\n", encoding="utf-8")
    count = 0
    for guide in GUIDES:
        for lang in UI:
            if lang not in guide:
                continue
            folder = ROOT / lang
            folder.mkdir(exist_ok=True)
            (folder / f"{guide['slug']}.html").write_text(page(guide, lang), encoding="utf-8")
            count += 1
    (ROOT / "index.html").write_text(index(), encoding="utf-8")
    (ROOT.parent / "sitemap.xml").write_text(sitemap(), encoding="utf-8")
    print(f"글 {count}쪽 · 목록 · sitemap.xml 을 만들었습니다")


if __name__ == "__main__":
    main()
