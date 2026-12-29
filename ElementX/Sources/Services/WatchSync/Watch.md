Watch command ကို ဖွင့်ထားတဲ့ RoomScreen က `WatchCommandBridge.shared.registerHandler` နဲ့ အလိုအလျောက် မှတ်ထားပြီး room ပိတ်ရင် unregister လုပ်ပါတယ်။

လက်ခံတဲ့ `type` တန်ဖိုးများ:
- `voice_command` / `ai` / `prompt` → `!ai <text>`
- `command` / `cmd` → `!cmd <text>`
- `message` / `send` → စာသားအတိုင်း ပို့
- `quick_action` (`action`: `status` / `stop` / `new` / `help`) → `!ai status`, `!ai stop`, `!ai new`, `!ai help`

`sync_request` ကို Room message မပို့ဘဲ iPhone ဘက်မှာ local reply ("Ready" / "No room open") ပြန်ပါတယ်။

Payload: `["type": "...", "text": "..."]` (သို့) `action` key ကို `text` အစား သုံးနိုင်ပါတယ်။
