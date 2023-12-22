<?php
add_action('after_setup_theme', function () {
    add_theme_support('title-tag');
    add_theme_support('responsive-embeds');
});
add_action('wp_enqueue_scripts', function () {
    wp_enqueue_style('inception-notes', get_stylesheet_uri(), [], '1.0');
});
