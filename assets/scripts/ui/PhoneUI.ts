import { Painter, paper, ink, gold } from "./Painter";
import { phone_data } from "../core/data";
import { NarrativeEngine } from "../core/NarrativeEngine";
import { cards } from "../core/types";
export class PhoneUI {
  code = "";
  page = 0;
  offset = 0;
  seen = new Set<number>();
  opened = 0;
  key(k: string, e: NarrativeEngine) {
    if (!e.run.flags.phone) {
      if (/^\d$/.test(k)) {
        this.code += k;
        if (this.code.length === 4) {
          e.run.flags.phone = this.code === phone_data.password;
          this.code = "";
        }
      }
      if (k === "backspace") this.code = this.code.slice(0, -1);
    } else if (/^[1-5]$/.test(k)) {
      this.page = Number(k);
      this.seen.add(this.page);
      this.offset = 0;
    } else if (k === "s") this.offset++;
    else if (k === "w") this.offset = Math.max(0, this.offset - 1);
  }
  draw(p: Painter, e: NarrativeEngine) {
    const c = p.c;
    c.save();
    c.translate(Math.max(0, 1 - (p.t - this.opened) * 6) * 520, 0);
    p.rect(745, 15, 515, 690, "#05070efc");
    p.rect(758, 29, 489, 663, "#202330");
    p.text("陆沉    /    星渊互动", 783, 68, 23);
    p.button("tab", "关闭", 1118, 44, 107);
    if (!e.run.flags.phone) {
      p.text(
        "锁定     " + this.code.padEnd(4, "＿"),
        1002,
        180,
        28,
        paper,
        "center",
      );
      for (let i = 0; i < 10; i++)
        p.button(
          "" + i,
          "" + i,
          821 + (i === 0 ? 1 : (i + 8) % 3) * 125,
          249 + Math.floor(((i + 9) % 10) / 3) * 87,
          108,
          68,
        );
    } else {
      const items: string[] = [];
      [...phone_data.accounts.map((a) => a.label), "新闻", "备忘"].forEach(
        (v, i) =>
          p.button(
            String(i + 1),
            String(i + 1) + v,
            768 + i * 94,
            111,
            90,
            44,
            i + 1 === this.page,
          ),
      );
      if (!this.page)
        items.push(
          "工作、家人、隐身。三个账号都属于我。",
          "按 1、2、3 依次查看，再按 Tab 收起。",
        );
      else if (this.page <= 3) {
        for (const a of phone_data.accounts[this.page - 1].chats) {
          if (a.unlock_day > e.run.day) continue;
          items.push("◆ " + a.contact_name);
          for (const m of a.messages)
            if (
              (!("unlock_day" in m) || Number(m.unlock_day) <= e.run.day) &&
              (!("min_deaths" in m) ||
                Number(m.min_deaths) <= e.meta.unlocked_deaths.length)
            )
              items.push((m.sender === "me" ? "我  " : "") + m.text);
        }
      } else if (this.page === 4)
        items.push(
          ...phone_data.news_feed
            .filter((a) => a.day <= e.run.day)
            .map((a) => a.title),
        );
      else
        items.push(
          ...e.meta.unlocked_deaths.map((i) => cards[i - 1][1].dejavu_hint),
        );
      const lines = items.flatMap((v) => v.match(/.{1,21}/gu) || []);
      this.offset = Math.min(this.offset, Math.max(0, lines.length - 12));
      lines
        .slice(this.offset, this.offset + 12)
        .forEach((v, i) =>
          p.text(v, 783, 197 + i * 34, 19, v.startsWith("◆") ? gold : paper),
        );
      p.button("w", "上翻", 786, 616, 103);
      p.button("s", "下翻", 904, 616, 103);
      p.text(
        e.node.allow_sneak_phone
          ? (4 - e.elapsed).toFixed(1) + " 秒"
          : "已读 " + [1, 2, 3].filter((k) => this.seen.has(k)).length + "/3",
        1040,
        641,
        20,
        gold,
      );
    }
    c.restore();
  }
}
