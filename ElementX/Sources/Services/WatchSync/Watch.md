Watch command ကို ဖွင့်ထားတဲ့ RoomScreen က `WatchCommandBridge.shared.registerHandler` နဲ့ အလိုအလျောက် မှတ်ထားပြီး room ပိတ်ရင် unregister လုပ်ပါတယ်။

လက်ခံတဲ့ `type` တန်ဖိုးများ:
- `voice_command` / `ai` / `prompt` → `!ai <text>`
- `command` / `cmd` → `!cmd <text>`
- `message` / `send` → စာသားအတိုင်း ပို့

Payload: `["type": "...", "text": "..."]` (သို့) `action` key ကို `text` အစား သုံးနိုင်ပါတယ်။
