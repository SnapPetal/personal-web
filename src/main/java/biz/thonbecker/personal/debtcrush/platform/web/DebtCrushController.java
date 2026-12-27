package biz.thonbecker.personal.debtcrush.platform.web;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

@Controller
public class DebtCrushController {

    @GetMapping("/debtcrush")
    public String debtCrush() {
        return "redirect:/debtcrush/index.html";
    }
}
