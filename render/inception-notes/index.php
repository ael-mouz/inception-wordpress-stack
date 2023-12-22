<!doctype html>
<html <?php language_attributes(); ?>>
<head>
<meta charset="<?php bloginfo('charset'); ?>">
<meta name="viewport" content="width=device-width, initial-scale=1">
<?php wp_head(); ?>
</head>
<body <?php body_class(); ?>>
<?php wp_body_open(); ?>
<header class="bar">
    <a class="brand" href="/?blog=1"><span aria-hidden="true"></span>Inception</a>
    <a href="/website/">Service directory <span aria-hidden="true">↗</span></a>
</header>
<main>
<?php if ( have_posts() ) : while ( have_posts() ) : the_post(); ?>
<article>
    <header class="cover">
        <div>
            <p class="tag"><?php echo is_page() ? 'Inception' : 'Engineering notes'; ?></p>
            <h1><?php if (!is_singular()) : ?><a href="<?php the_permalink(); ?>"><?php endif; ?><?php the_title(); ?><?php if (!is_singular()) : ?></a><?php endif; ?></h1>
            <p class="by">By <?php the_author(); ?></p>
        </div>
        <svg aria-hidden="true" viewBox="0 0 310 244" fill="none">
            <defs>
                <pattern id="grid-<?php the_ID(); ?>" width="14" height="14" patternUnits="userSpaceOnUse">
                    <circle cx="7" cy="7" r="1" fill="#609d98" opacity=".55"/>
                </pattern>
            </defs>
            <rect width="310" height="244" fill="url(#grid-<?php the_ID(); ?>)"/>
            <?php foreach ([94 => '#184653', 52 => '#24877f', 10 => '#79efcc'] as $y => $color) : ?>
            <g transform="translate(0 <?php echo (int) $y; ?>)" stroke="<?php echo esc_attr($color); ?>" stroke-width="2" stroke-linejoin="round">
                <path d="M34 64 155 6 276 64V82L155 140 34 82Z" fill="#09232e"/>
                <path d="M34 64 155 6 276 64 155 122Z" fill="<?php echo esc_attr($color); ?>"/>
                <path d="M155 122V140M222 100l34-16"/>
                <path d="M54 81l4 2m6 3 4 2" stroke="#a3ffdf" stroke-linecap="round"/>
            </g>
            <?php endforeach; ?>
            <path d="M115 73l22-10m-22 10 22 10m58-20-22-10m22 10-22 10m-9-24-18 38" stroke="#103841" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
        </svg>
    </header>
    <div class="copy"><?php the_content(); ?></div>
</article>
<?php endwhile; the_posts_navigation(); else : ?>
    <h1>Page unavailable</h1><a href="/?blog=1">Back to the blog</a>
<?php endif; ?>
</main>
<footer class="bar"><a href="/?blog=1">Inception / Blog</a><a href="https://github.com/ael-mouz/inception-wordpress-stack">Source on GitHub ↗</a></footer>
<?php wp_footer(); ?>
</body>
</html>
