function fish_right_prompt
    if functions -q __archnoir_original_right_prompt
        __archnoir_original_right_prompt
        printf "  "
    end
    set_color 8b929a
    printf "◷ %s" (date "+%H:%M")
    set_color normal
end
