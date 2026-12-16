import { Painter, red, paper } from "./Painter";
import { endings } from "../core/types";
export function ending(p: Painter, id: string) {
  const i = endings.findIndex((k) => k === id);
  p.rect(0, 0, 1280, 720, "#110f19ef");
  p.backdrop(
    i === 3 ? "home" : i === 1 ? "luxury" : "lift",
    i === 3 ? 0 : 1,
    -98,
    -43,
    1510,
    770,
  );
  p.rect(0, 0, 1280, 720, "#050507be");
  p.actor("lu_chen", 950, 605, 1.3, -1);
  p.film();
  p.image("ending_" + i, 660, 88, 610, 528);
  p.text(
    [
      "地下室的永恒",
      "精致的猎犬",
      "门框上的头颅",
      "破镜重生",
      "体面的退场",
      "血色假面之家",
      "终局夜被吞噬",
    ][i],
    85,
    209,
    60,
    paper,
    "left",
    true,
  );
  p.wrap(
    [
      "她每天都来。没有窗，我只能凭她换过几次裙子来数日子。",
      "宝石扣合。她收起了写着我名字的病历。",
      "门框比昨天低了一寸。我又听见了碎瓷声。",
      "六个人站在第一班车的站台。手机跳到了第八天。",
      "游戏准时发售。我把最后一串钥匙交给了林微。",
      "全家福里，每一个人都戴着我的脸。",
      "灯亮了。玻璃那头的人走了出来，替我向家人道晚安。",
    ][i],
    88,
    318,
    560,
    26,
  );
  if (i === 3)
    p.wrap(
      "【00】第十把椅子，留给没能走到今天的你。这一次，不用再坐下了。",
      88,
      442,
      580,
      21,
      red,
    );
  p.button("escape", "回到标题", 88, 560, 222);
}
