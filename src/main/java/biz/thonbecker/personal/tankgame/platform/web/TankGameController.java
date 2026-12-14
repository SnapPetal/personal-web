package biz.thonbecker.personal.tankgame.platform.web;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

@Controller
public class TankGameController {

    @GetMapping("/tankgame")
    public String tankGame() {
        return "redirect:/tankgame/index.html";
    }
}
