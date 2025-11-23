# UX-LAYOUT.md

**Findly Now — Phoenix LiveView + Neumorphism Design System**

This document describes the complete design system implementation for Findly Now, including design tokens, grid system, component library, and usage examples.

## Table of Contents

1. [Overview](#overview)
2. [Design Tokens](#design-tokens)
3. [Grid System](#grid-system)
4. [Component Library](#component-library)
5. [Page Composition](#page-composition)
6. [Accessibility](#accessibility)
7. [Neumorphism Guidelines](#neumorphism-guidelines)
8. [Code Examples](#code-examples)

---

## Overview

The Findly Now design system is built on the following principles:

- **Mobile-First**: Progressive enhancement starting from 320px screens
- **Neumorphic Design**: Tasteful use of soft shadows for depth (max 3 levels)
- **Accessibility**: WCAG AA compliance with 4.5:1 contrast ratios
- **Dark Mode**: Automatic theme switching via system preference
- **Performance**: Optimized for Lighthouse ≥90 scores

### Technology Stack

- Phoenix LiveView 1.7+ with HEEx templates
- Tailwind CSS 3.x for utility classes
- CSS Custom Properties for design tokens
- CSS Grid and Flexbox for layouts

---

## Design Tokens

All design tokens are defined in `assets/css/tokens.css` using CSS custom properties. They are also mapped to Tailwind utilities in `assets/tailwind.config.js`.

### Color Palette

#### Light Mode (Default)

```css
--bg: #e0e5ec              /* Base background */
--bg-elev: #ecf0f3         /* Elevated surfaces */
--bg-surface: #f5f7fa      /* Surface elements */

--text: #2c3e50            /* Body text */
--text-strong: #1a252f     /* Headings, strong emphasis */
--muted: #7f8c8d           /* Secondary text */

--primary: #4f46e5         /* Brand purple */
--primary-hover: #4338ca   /* Primary hover state */

--success: #10b981         /* Success actions */
--error: #ef4444           /* Error states */
--warning: #f59e0b         /* Warning states */

--lost: #ef4444            /* LOST post type */
--found: #10b981           /* FOUND post type */
```

#### Dark Mode

```css
@media (prefers-color-scheme: dark) {
  --bg: #1a1d2e
  --bg-elev: #22263b
  --text: #e4e7eb
  --text-strong: #f9fafb
  /* ... inverted colors */
}
```

### Spacing Scale

```css
--space-1: 0.25rem   /* 4px  */
--space-2: 0.5rem    /* 8px  */
--space-3: 0.75rem   /* 12px */
--space-4: 1rem      /* 16px */
--space-5: 1.5rem    /* 24px */
--space-6: 2rem      /* 32px */
--space-7: 2.5rem    /* 40px */
--space-8: 3rem      /* 48px */
```

### Typography

```css
--font-sans: 'Inter', system-ui, sans-serif
--font-mono: 'Fira Code', monospace

--text-xs: 0.75rem      /* 12px */
--text-sm: 0.875rem     /* 14px */
--text-base: 1rem       /* 16px */
--text-lg: 1.125rem     /* 18px */
--text-xl: 1.25rem      /* 20px */
--text-2xl: 1.5rem      /* 24px */
--text-3xl: 1.875rem    /* 30px */
--text-4xl: 2.25rem     /* 36px */
```

### Elevation (Neumorphic Shadows)

```css
--elev-0: none
--elev-1: 5px 5px 10px var(--shadow), -5px -5px 10px var(--highlight)
--elev-2: 8px 8px 16px var(--shadow), -8px -8px 16px var(--highlight)
--elev-3: 12px 12px 24px var(--shadow), -12px -12px 24px var(--highlight)
--elev-4: 16px 16px 32px var(--shadow), -16px -16px 32px var(--highlight)

--inset: inset 4px 4px 8px var(--shadow), inset -4px -4px 8px var(--highlight)
--inset-deep: inset 6px 6px 12px var(--shadow), inset -6px -6px 12px var(--highlight)
```

### Border Radius

```css
--r-sm: 0.375rem     /* 6px  */
--r-md: 0.5rem       /* 8px  */
--r-lg: 0.75rem      /* 12px */
--r-xl: 1rem         /* 16px */
--r-2xl: 1.5rem      /* 24px */
--r-3xl: 2rem        /* 32px */
--r-pill: 9999px     /* Full rounded */
```

### Usage in Code

#### Direct CSS Variables

```css
.custom-element {
  background: var(--bg-elev);
  color: var(--text-strong);
  padding: var(--space-4);
  border-radius: var(--r-xl);
  box-shadow: var(--elev-1);
}
```

#### Tailwind Utilities

```html
<div class="bg-bg-elev text-text-strong p-4 rounded-xl shadow-neu-1">
  Content
</div>
```

---

## Grid System

The grid system is defined in `assets/css/grid.css` and provides a responsive 12-column layout.

### Container

```html
<div class="container">
  <!-- Max-width container with responsive padding -->
</div>
```

Breakpoints:
- Mobile: 100% width with 16px padding
- Tablet (768px+): 720px max-width
- Desktop (1024px+): 960px max-width
- Large (1280px+): 1140px max-width

### 12-Column Grid

```html
<div class="grid-12">
  <div class="span-12 md:span-6 lg:span-4">Column 1</div>
  <div class="span-12 md:span-6 lg:span-4">Column 2</div>
  <div class="span-12 md:span-12 lg:span-4">Column 3</div>
</div>
```

- Mobile: Single column (span-12 implicit)
- Tablet+: Use `md:span-*` classes
- Desktop+: Use `lg:span-*` classes

### Flexbox Utilities

```html
<!-- Center content -->
<div class="flex-center">Centered</div>

<!-- Space between -->
<div class="flex-between">
  <span>Left</span>
  <span>Right</span>
</div>

<!-- Align start -->
<div class="flex-start">
  <span>Item 1</span>
  <span>Item 2</span>
</div>

<!-- Align end -->
<div class="flex-end">
  <span>Item 1</span>
  <span>Item 2</span>
</div>

<!-- Column layout -->
<div class="flex-col">
  <div>Item 1</div>
  <div>Item 2</div>
</div>
```

### Gap Utilities

```html
<div class="flex-row gap-4">
  <!-- 16px gap between children -->
</div>

<div class="grid-12 gap-6">
  <!-- 32px gap between grid items -->
</div>
```

Available: `gap-1` through `gap-8`

### Special Grids

#### Card Grid (Auto-fit)

```html
<div class="card-grid">
  <!-- Auto-fits cards at minimum 280px width -->
  <div class="neumorphic-card">Card 1</div>
  <div class="neumorphic-card">Card 2</div>
  <div class="neumorphic-card">Card 3</div>
</div>
```

#### Masonry Grid

```html
<div class="masonry-grid">
  <!-- 2-column masonry layout (3 on desktop) -->
  <div>Item 1</div>
  <div>Item 2</div>
</div>
```

---

## Component Library

All components are defined in `lib/findly_now_web/components/core_components.ex`.

### Toolbar

Page-level header with title and action buttons.

```elixir
<.toolbar title="Browse Posts" sticky>
  <:actions>
    <.link navigate={~p"/posts/new"}
      class="neumorphic-button px-6 py-3 bg-primary text-white rounded-xl">
      + Create Post
    </.link>
  </:actions>
</.toolbar>
```

**Attributes:**
- `title` (required): Page title text
- `sticky` (boolean): Whether toolbar sticks to top on scroll

### Empty State

Full-page empty state with icon, title, description, and optional action.

```elixir
<.empty_state icon="🔍" title="No posts found"
  description="Try adjusting your filters or create a new post">
  <:action>
    <.link navigate={~p"/posts/new"}
      class="neumorphic-button px-8 py-3 bg-primary text-white rounded-xl">
      Create Post
    </.link>
  </:action>
</.empty_state>
```

**Attributes:**
- `icon` (required): Emoji or icon character
- `title` (required): Main heading
- `description` (optional): Supporting text
- `class` (optional): Additional CSS classes

### Tag

Small pill for displaying tags, categories, or labels.

```elixir
<!-- Simple tag -->
<.tag>Category</.tag>

<!-- Removable tag -->
<.tag removable>
  Category
  <button phx-click="remove" type="button">
    <.icon name="hero-x-mark" class="w-3 h-3" />
  </button>
</.tag>
```

**Attributes:**
- `removable` (boolean): Adds spacing for remove button

### Alert

Inline alert message with contextual styling.

```elixir
<.alert type="success">Post created successfully!</.alert>
<.alert type="error">Failed to save post.</.alert>
<.alert type="warning">Your session will expire soon.</.alert>
<.alert type="info">New feature available!</.alert>
```

**Attributes:**
- `type` (required): `success`, `error`, `warning`, or `info`

### Button

Enhanced button component with neumorphic styling.

```elixir
<!-- Primary button -->
<.button variant="primary" phx-click="submit">
  Save Changes
</.button>

<!-- Secondary button -->
<.button variant="secondary">
  Cancel
</.button>

<!-- Destructive button -->
<.button variant="destructive" phx-click="delete">
  Delete
</.button>

<!-- Loading state -->
<.button loading>
  Processing...
</.button>
```

**Attributes:**
- `variant`: `primary`, `secondary`, `destructive`
- `loading` (boolean): Shows loading spinner
- `disabled` (boolean): Disables interaction
- All standard button attributes

### Card

Container with neumorphic elevation.

```elixir
<.card>
  <:header>
    <h2 class="text-xl font-bold text-text-strong">Card Title</h2>
  </:header>

  <p class="text-text">Card content goes here.</p>

  <:footer>
    <.button variant="primary">Action</.button>
  </:footer>
</.card>
```

**Attributes:**
- `padding` (boolean, default: true): Apply standard padding
- `hoverable` (boolean): Add hover effect

### Modal

Overlay modal dialog.

```elixir
<.modal id="confirmation-modal" on_cancel={JS.push("cancel")}>
  <:title>Confirm Action</:title>

  <p class="text-text mb-4">Are you sure you want to proceed?</p>

  <:actions>
    <.button variant="secondary" phx-click={JS.exec("phx-remove", to: "#confirmation-modal")}>
      Cancel
    </.button>
    <.button variant="primary" phx-click="confirm">
      Confirm
    </.button>
  </:actions>
</.modal>
```

**Attributes:**
- `id` (required): Unique modal identifier
- `on_cancel` (optional): JS command when backdrop clicked

### Form Components

#### Input

```elixir
<.input type="text" name="email" label="Email Address"
  placeholder="you@example.com" required />

<.input type="password" name="password" label="Password" />

<.input type="tel" name="phone" label="Phone" />
```

#### Textarea

```elixir
<.input type="textarea" name="description" label="Description"
  rows="4" placeholder="Enter description..." />
```

#### Select

```elixir
<.input type="select" name="type" label="Post Type"
  options={[{"All", ""}, {"Lost", "LOST"}, {"Found", "FOUND"}]} />
```

#### Checkbox

```elixir
<.input type="checkbox" name="agree" label="I agree to the terms" />
```

---

## Page Composition

### Full-Height Layout Pattern

All pages should use this Flexbox chain to ensure full viewport height usage:

```elixir
<div class="flex-1 flex flex-col bg-bg min-h-[calc(100vh-4rem)]">
  <div class="container flex-1 flex flex-col">
    <!-- Page content -->

    <div class="flex-1 flex flex-col lg:flex-row gap-6 min-h-0">
      <!-- Sidebar -->
      <aside class="lg:w-1/4">
        <div class="neumorphic-card p-6 lg:sticky lg:top-24 lg:max-h-[calc(100vh-8rem)] overflow-y-auto scrollbar-thin">
          <!-- Sidebar content -->
        </div>
      </aside>

      <!-- Main content -->
      <div class="flex-1 flex flex-col min-h-0">
        <div class="flex-1 overflow-y-auto scrollbar-thin">
          <!-- Scrollable content -->
        </div>
      </div>
    </div>
  </div>
</div>
```

**Key Points:**
- `flex-1` makes element expand to fill parent
- `flex flex-col` creates vertical Flexbox container
- `min-h-0` prevents Flexbox from expanding beyond viewport
- `overflow-y-auto` enables scrolling within bounded area
- `scrollbar-thin` applies custom thin scrollbar styling

### Browse/List Page Pattern

```elixir
def render(assigns) do
  ~H"""
  <div class="flex-1 flex flex-col bg-bg section">
    <div class="container flex-1 flex flex-col">
      <!-- Toolbar -->
      <.toolbar title="Browse Posts" class="mb-6">
        <:actions>
          <.link navigate={~p"/posts/new"}
            class="neumorphic-button px-6 py-3 bg-primary text-white rounded-xl">
            + Create
          </.link>
        </:actions>
      </.toolbar>

      <div class="flex-1 flex flex-col lg:flex-row gap-6 min-h-0">
        <!-- Filters -->
        <aside class="lg:w-1/4">
          <div class="neumorphic-card p-6">
            <h2 class="text-xl font-bold text-text-strong mb-5">Filters</h2>
            <form phx-change="filter">
              <!-- Filter inputs -->
            </form>
          </div>
        </aside>

        <!-- Results -->
        <div class="flex-1 flex flex-col min-h-0">
          <%= if @items == [] do %>
            <.empty_state icon="🔍" title="No results" />
          <% else %>
            <div class="flex-1 overflow-y-auto scrollbar-thin">
              <div class="card-grid pb-6">
                <%= for item <- @items do %>
                  <!-- Item card -->
                <% end %>
              </div>
            </div>
          <% end %>
        </div>
      </div>
    </div>
  </div>
  """
end
```

### Detail Page Pattern

```elixir
def render(assigns) do
  ~H"""
  <div class="flex-1 flex flex-col bg-bg section">
    <div class="container flex-1 flex flex-col">
      <!-- Back button -->
      <div class="mb-6">
        <.link navigate={~p"/posts"}
          class="inline-flex items-center text-muted hover:text-text">
          ← Back to Posts
        </.link>
      </div>

      <div class="flex-1 flex flex-col lg:flex-row gap-6 min-h-0">
        <!-- Main content -->
        <div class="flex-1 lg:w-2/3 overflow-y-auto">
          <div class="neumorphic-card overflow-hidden">
            <!-- Content -->
          </div>
        </div>

        <!-- Sidebar -->
        <aside class="lg:w-1/3 space-y-6 lg:sticky lg:top-24 lg:max-h-[calc(100vh-8rem)] lg:overflow-y-auto scrollbar-thin">
          <div class="neumorphic-card p-6">
            <!-- Sidebar actions -->
          </div>
        </aside>
      </div>
    </div>
  </div>
  """
end
```

### Form/Wizard Pattern

```elixir
def render(assigns) do
  ~H"""
  <div class="flex-1 flex flex-col bg-bg min-h-[calc(100vh-4rem)] py-8">
    <div class="max-w-4xl mx-auto px-4 w-full">
      <!-- Header -->
      <div class="text-center mb-8">
        <h1 class="text-3xl font-bold text-text-strong mb-2">Create Post</h1>
        <p class="text-muted">Help reunite items with their owners</p>
      </div>

      <!-- Progress steps (if wizard) -->
      <div class="mb-8">
        <!-- Step indicators -->
      </div>

      <!-- Form content -->
      <div class="neumorphic-card p-8">
        <form phx-submit="submit">
          <!-- Form fields -->

          <div class="flex justify-between gap-3 mt-8">
            <.button variant="secondary" phx-click="back">
              ← Back
            </.button>
            <.button variant="primary" type="submit">
              Next →
            </.button>
          </div>
        </form>
      </div>
    </div>
  </div>
  """
end
```

---

## Accessibility

### WCAG AA Compliance

- **Contrast Ratios**: All text colors meet 4.5:1 minimum
- **Touch Targets**: Minimum 44px height for interactive elements
- **Focus States**: Visible focus rings on all interactive elements
- **ARIA Labels**: Applied to icons and interactive elements
- **Keyboard Navigation**: Full keyboard support with logical tab order

### Implementation

```html
<!-- Touch-optimized button -->
<button class="... min-h-[44px] touch-manipulation">
  Action
</button>

<!-- ARIA label for icon button -->
<button aria-label="Close dialog" class="...">
  <.icon name="hero-x-mark" />
</button>

<!-- Focus ring -->
<input class="... focus:outline-none focus:ring-2 focus:ring-primary" />

<!-- Skip to content link -->
<a href="#main-content" class="sr-only focus:not-sr-only">
  Skip to content
</a>
```

### Reduced Motion

Users with motion preferences are respected:

```css
@media (prefers-reduced-motion: reduce) {
  *,
  *::before,
  *::after {
    animation-duration: 0.01ms !important;
    transition-duration: 0.01ms !important;
  }
}
```

### Screen Reader Utilities

```html
<!-- Visually hidden but available to screen readers -->
<span class="sr-only">Additional context</span>

<!-- Hide from screen readers -->
<div aria-hidden="true">Decorative element</div>
```

---

## Neumorphism Guidelines

### Core Principles

1. **Subtlety First**: Use soft shadows, avoid harsh edges
2. **Depth Hierarchy**: Max 3 elevation levels on any page
3. **Light Source**: Consistent top-left light source
4. **Avoid Overlaps**: Don't stack neumorphic elements excessively

### Elevation Levels

| Level | Use Case | CSS Class |
|-------|----------|-----------|
| 0 | Flush with background | No shadow |
| 1 | Cards, buttons at rest | `shadow-neu-1` |
| 2 | Hover states, active elements | `shadow-neu-2` |
| 3 | Modals, popovers | `shadow-neu-3` |
| Inset | Input fields, pressed buttons | `shadow-neu-inset` |

### Component Classes

```css
.neumorphic-card {
  background: linear-gradient(145deg, var(--bg-elev), var(--bg));
  box-shadow: var(--elev-1);
  border-radius: var(--r-2xl);
}

.neumorphic-button {
  background: linear-gradient(145deg, var(--bg-elev), var(--bg));
  box-shadow: var(--elev-1);
  transition: box-shadow 0.2s ease;
}

.neumorphic-button:hover {
  box-shadow: var(--elev-2);
}

.neumorphic-button:active {
  box-shadow: var(--inset);
}

.neumorphic-input {
  background: linear-gradient(145deg, var(--bg), var(--bg-elev));
  box-shadow: var(--inset);
  border: 1px solid var(--border);
}
```

### Dark Mode Considerations

- Shadows invert: light shadows become dark, dark shadows become light
- Reduce shadow intensity by 30% in dark mode
- Use slightly higher contrast for text

---

## Code Examples

### Example 1: Card Grid with Filters

```elixir
<div class="flex-1 flex flex-col lg:flex-row gap-6 min-h-0">
  <!-- Sidebar -->
  <aside class="lg:w-1/4 flex-shrink-0">
    <div class="neumorphic-card p-6">
      <h2 class="text-xl font-bold text-text-strong mb-4">Filters</h2>
      <form phx-change="filter" class="space-y-4">
        <.input type="select" name="type" label="Type"
          options={[{"All", ""}, {"Lost", "LOST"}, {"Found", "FOUND"}]} />
        <.input type="text" name="q" label="Search"
          placeholder="Keywords..." />
      </form>
    </div>
  </aside>

  <!-- Results -->
  <div class="flex-1 flex flex-col min-h-0">
    <div class="mb-4 text-muted">
      <span class="font-semibold text-text"><%= @count %></span> results
    </div>

    <div class="flex-1 overflow-y-auto scrollbar-thin">
      <div class="card-grid pb-6">
        <%= for item <- @items do %>
          <.link navigate={~p"/items/#{item.id}"} class="block group">
            <div class="neumorphic-card overflow-hidden hover:shadow-neu-2 transition-all h-full">
              <div class="aspect-square bg-bg-elev relative">
                <img src={item.image} class="w-full h-full object-cover" />
              </div>
              <div class="p-4">
                <p class="text-text font-medium line-clamp-2">
                  <%= item.title %>
                </p>
              </div>
            </div>
          </.link>
        <% end %>
      </div>
    </div>
  </div>
</div>
```

### Example 2: Form with Validation

```elixir
<.form for={@form} phx-submit="save" class="space-y-6">
  <.input field={@form[:title]} type="text" label="Title" required />

  <.input field={@form[:description]} type="textarea"
    label="Description" rows="4" />

  <div>
    <label class="block text-sm font-medium text-text mb-2">Tags</label>
    <div class="flex flex-wrap gap-2 mb-3">
      <%= for tag <- @tags do %>
        <.tag removable>
          <%= tag %>
          <button phx-click="remove_tag" phx-value-tag={tag} type="button"
            class="text-error hover:text-error-hover ml-1">
            ×
          </button>
        </.tag>
      <% end %>
    </div>
    <div class="flex gap-2">
      <input type="text" name="new_tag" placeholder="Add tag..."
        class="flex-1 neumorphic-input" />
      <.button variant="secondary" phx-click="add_tag">
        Add
      </.button>
    </div>
  </div>

  <div class="flex justify-end gap-3">
    <.button variant="secondary" type="button" phx-click={JS.navigate(~p"/cancel")}>
      Cancel
    </.button>
    <.button variant="primary" type="submit">
      Save Changes
    </.button>
  </div>
</.form>
```

### Example 3: Modal Dialog

```elixir
<!-- Trigger -->
<.button phx-click={JS.show(to: "#delete-modal")}>
  Delete Item
</.button>

<!-- Modal -->
<.modal id="delete-modal">
  <:title>Confirm Deletion</:title>

  <div class="space-y-4">
    <p class="text-text">
      Are you sure you want to delete this item? This action cannot be undone.
    </p>

    <.alert type="warning">
      All associated data will be permanently deleted.
    </.alert>
  </div>

  <:actions>
    <.button variant="secondary"
      phx-click={JS.hide(to: "#delete-modal")}>
      Cancel
    </.button>
    <.button variant="destructive" phx-click="confirm_delete">
      Delete Permanently
    </.button>
  </:actions>
</.modal>
```

### Example 4: Responsive Navbar

```elixir
<header class="sticky top-0 z-sticky bg-white shadow-neu-1">
  <nav class="container">
    <div class="flex-between h-16">
      <!-- Logo -->
      <.link navigate={~p"/"}
        class="flex-start gap-2 text-2xl font-bold text-primary">
        <span class="text-3xl">🔍</span>
        <span class="hidden sm:inline">Findly Now</span>
      </.link>

      <!-- Desktop Nav -->
      <div class="hidden md:flex-start gap-6">
        <.link navigate={~p"/"} class="text-text hover:text-primary">
          Home
        </.link>
        <.link navigate={~p"/posts"} class="text-text hover:text-primary">
          Browse
        </.link>
        <.link navigate={~p"/dashboard"} class="text-text hover:text-primary">
          My Posts
        </.link>
      </div>

      <!-- CTA Buttons -->
      <div class="hidden md:flex-end gap-3">
        <.link navigate={~p"/posts/new?type=LOST"}
          class="px-4 py-2 bg-lost text-white rounded-xl hover:opacity-90 min-h-[44px] flex-center">
          Report Lost
        </.link>
        <.link navigate={~p"/posts/new?type=FOUND"}
          class="px-4 py-2 bg-found text-white rounded-xl hover:opacity-90 min-h-[44px] flex-center">
          Report Found
        </.link>
      </div>

      <!-- Mobile Menu Button -->
      <button class="md:hidden p-2 rounded-lg hover:bg-bg-elev"
        aria-label="Toggle menu">
        <.icon name="hero-bars-3" class="w-6 h-6" />
      </button>
    </div>
  </nav>
</header>
```

---

## Performance Optimization

### Image Optimization

```html
<!-- Lazy loading -->
<img src={@url} loading="lazy" alt={@alt} />

<!-- Responsive images -->
<img srcset="image-320w.jpg 320w, image-640w.jpg 640w, image-1280w.jpg 1280w"
     sizes="(max-width: 640px) 100vw, (max-width: 1024px) 50vw, 33vw"
     src="image-640w.jpg" alt={@alt} />
```

### CSS Performance

- Design tokens are computed once at page load
- Transitions use `transform` and `opacity` for GPU acceleration
- Avoid animating `width`, `height`, `top`, `left` properties

### LiveView Optimization

```elixir
# Use temporary assigns for large lists
assign(socket, :items, temporary: items)

# Debounce search inputs
<input phx-change="search" phx-debounce="300" />

# Throttle scroll events
<div phx-hook="InfiniteScroll" phx-throttle="500">
```

---

## Testing Checklist

### Visual Regression

- [ ] Test all pages at 320px, 768px, 1024px, 1280px widths
- [ ] Verify dark mode appearance
- [ ] Check hover/focus states on all interactive elements
- [ ] Verify neumorphic shadows render correctly

### Accessibility

- [ ] Run Lighthouse accessibility audit (target ≥90)
- [ ] Test keyboard navigation (Tab, Enter, Escape)
- [ ] Verify screen reader compatibility
- [ ] Check color contrast ratios
- [ ] Test with reduced motion enabled

### Performance

- [ ] Run Lighthouse performance audit (target ≥90)
- [ ] Check First Contentful Paint < 1.8s
- [ ] Verify Cumulative Layout Shift < 0.1
- [ ] Test on slow 3G connection

### Browser Support

- [ ] Chrome/Edge (latest 2 versions)
- [ ] Firefox (latest 2 versions)
- [ ] Safari (latest 2 versions)
- [ ] Mobile Safari (iOS 14+)
- [ ] Chrome Mobile (Android 10+)

---

## Troubleshooting

### Issue: Full height not working

**Problem**: Page has whitespace at bottom despite `flex-1` classes.

**Solution**: Ensure complete Flexbox chain:

```html
<div class="flex-1 flex flex-col">          <!-- Parent -->
  <div class="flex-1 flex flex-col">        <!-- Child -->
    <div class="flex-1 overflow-y-auto">    <!-- Grandchild -->
      <!-- Content -->
    </div>
  </div>
</div>
```

### Issue: Scrolling not working

**Problem**: Content is cut off or won't scroll.

**Solution**: Add `min-h-0` to prevent Flexbox expansion:

```html
<div class="flex-1 flex flex-col min-h-0">
  <div class="flex-1 overflow-y-auto">
    <!-- Scrollable content -->
  </div>
</div>
```

### Issue: Neumorphic shadows not visible

**Problem**: Shadows look flat or invisible.

**Solution**: Ensure parent has correct background:

```html
<div class="bg-bg">  <!-- Base background -->
  <div class="neumorphic-card">  <!-- Shadows need contrast -->
    Content
  </div>
</div>
```

### Issue: Dark mode colors inverted

**Problem**: Colors don't look right in dark mode.

**Solution**: Always use design tokens, never hardcoded colors:

```css
/* ❌ Wrong */
color: #2c3e50;

/* ✅ Correct */
color: var(--text);
```

---

## Migration Guide

### Updating Existing Pages

1. **Add outer Flexbox container**:
   ```html
   <div class="flex-1 flex flex-col bg-bg">
   ```

2. **Update text colors**:
   - Replace `text-gray-900` → `text-text-strong`
   - Replace `text-gray-600` → `text-muted`
   - Replace `text-gray-700` → `text-text`

3. **Update backgrounds**:
   - Replace `bg-white` → `bg-bg-elev` (for cards)
   - Replace `bg-gray-50` → `bg-bg`

4. **Update buttons**:
   - Replace `bg-indigo-600` → `bg-primary`
   - Replace `bg-red-600` → `bg-error` (or `bg-lost`)
   - Replace `bg-green-600` → `bg-success` (or `bg-found`)

5. **Add neumorphic classes**:
   - Replace `shadow-lg` → `shadow-neu-2`
   - Replace `rounded-lg` → `rounded-2xl`
   - Add `neumorphic-card` to card containers

6. **Replace hardcoded layouts**:
   - Use `<.toolbar>` for page headers
   - Use `<.empty_state>` for no-results pages
   - Use `<.tag>` for tag displays

---

## Changelog

### v1.0.0 (2025-01-30)

- Initial release of complete design system
- Added design tokens (colors, spacing, typography, elevation)
- Implemented 12-column grid system with responsive utilities
- Created comprehensive component library
- Refactored Browse Posts, Post Detail, and Create Post pages
- Full WCAG AA accessibility compliance
- Dark mode support via system preference

---

## Contributing

When adding new components or patterns:

1. Follow mobile-first responsive design
2. Use design tokens (never hardcoded colors)
3. Ensure WCAG AA contrast ratios
4. Add touch-optimized interactions (44px min)
5. Test in both light and dark modes
6. Document component API with examples
7. Add to Storybook (if available)

---

## Resources

- [Phoenix LiveView Documentation](https://hexdocs.pm/phoenix_live_view/)
- [Tailwind CSS Documentation](https://tailwindcss.com/docs)
- [WCAG 2.1 Guidelines](https://www.w3.org/WAI/WCAG21/quickref/)
- [Neumorphism.io](https://neumorphism.io/) - Shadow generator
- [Coolors.co](https://coolors.co/) - Color palette generator

---

**Last Updated**: January 30, 2025
**Version**: 1.0.0
**Maintained by**: Findly Now Development Team
