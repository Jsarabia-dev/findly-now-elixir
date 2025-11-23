defmodule FindlyNowWeb.CoreComponents do
  @moduledoc """
  Core UI components with neumorphic design system.

  This module provides reusable components that follow our neumorphic
  design principles while maintaining WCAG AA accessibility standards.
  """
  use Phoenix.Component
  use Gettext, backend: FindlyNowWeb.Gettext

  alias Phoenix.LiveView.JS

  # ============================================
  # Button Components
  # ============================================

  @doc """
  Renders a neumorphic button with various styles.

  ## Examples

      <.button>Send</.button>
      <.button variant="primary" phx-click="save">Save</.button>
      <.button variant="ghost" navigate={~p"/posts"}>Cancel</.button>
  """
  attr :type, :string, default: "button"
  attr :variant, :string, default: "secondary", values: ~w(primary secondary ghost)
  attr :class, :string, default: ""
  attr :disabled, :boolean, default: false
  attr :loading, :boolean, default: false
  attr :rest, :global, include: ~w(navigate patch phx-click phx-target phx-value-*)

  slot :inner_block, required: true
  slot :left_icon
  slot :right_icon

  def button(assigns) do
    ~H"""
    <button
      type={@type}
      class={[
        button_variant_class(@variant),
        @loading && "phx-submit-loading",
        @class
      ]}
      disabled={@disabled || @loading}
      {@rest}
    >
      <span :if={@left_icon != []} class="mr-2">
        <%= render_slot(@left_icon) %>
      </span>

      <span :if={@loading} class="spinner mr-2"></span>

      <%= render_slot(@inner_block) %>

      <span :if={@right_icon != []} class="ml-2">
        <%= render_slot(@right_icon) %>
      </span>
    </button>
    """
  end

  defp button_variant_class("primary"), do: "neu-button-primary"
  defp button_variant_class("secondary"), do: "neu-button-secondary"
  defp button_variant_class("ghost"), do: "neu-button-ghost"
  defp button_variant_class(_), do: "neu-button-secondary"

  # ============================================
  # Card Components
  # ============================================

  @doc """
  Renders a neumorphic card container.

  ## Examples

      <.card>
        <:header>
          <h3>Card Title</h3>
        </:header>
        Card content goes here
        <:footer>
          <.button>Action</.button>
        </:footer>
      </.card>
  """
  attr :class, :string, default: ""
  attr :hover, :boolean, default: false

  slot :header
  slot :inner_block, required: true
  slot :footer
  slot :media

  def card(assigns) do
    ~H"""
    <div class={["neu-card", @hover && "hover:shadow-neu-raised", @class]}>
      <div :if={@media != []} class="-m-6 mb-6 md:-m-8 md:mb-8">
        <%= render_slot(@media) %>
      </div>

      <div :if={@header != []} class="mb-4">
        <%= render_slot(@header) %>
      </div>

      <div>
        <%= render_slot(@inner_block) %>
      </div>

      <div :if={@footer != []} class="mt-6 pt-6 border-t border-bg-base">
        <%= render_slot(@footer) %>
      </div>
    </div>
    """
  end

  # ============================================
  # Form Components
  # ============================================

  @doc """
  Renders a neumorphic text input.

  ## Examples

      <.input field={@form[:email]} type="email" label="Email" />
      <.input field={@form[:name]} label="Name" required />
  """
  attr :id, :any, default: nil
  attr :name, :any
  attr :label, :string
  attr :value, :any

  attr :type, :string,
    default: "text",
    values: ~w(text email password tel number date datetime-local time url search)

  attr :field, Phoenix.HTML.FormField,
    doc: "a form field struct retrieved from the form, for example: @form[:email]"

  attr :errors, :list, default: []
  attr :checked, :boolean, doc: "the checked flag for checkbox inputs"
  attr :prompt, :string, default: nil, doc: "the prompt for select inputs"
  attr :options, :list, doc: "the options to pass to Phoenix.HTML.Form.options_for_select/2"
  attr :multiple, :boolean, default: false, doc: "the multiple flag for select inputs"

  attr :required, :boolean, default: false
  attr :placeholder, :string, default: nil
  attr :readonly, :boolean, default: false
  attr :disabled, :boolean, default: false
  attr :autocomplete, :string, default: nil

  attr :class, :string, default: ""

  attr :rest, :global,
    include: ~w(accept autocorrect autocapitalize min max minlength maxlength pattern step)

  slot :left_icon
  slot :right_icon

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(field.errors, &translate_error(&1)))
    |> assign_new(:name, fn -> if assigns.multiple, do: field.name <> "[]", else: field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assign_new(assigns, :checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)

    ~H"""
    <div class="flex items-center">
      <input type="hidden" name={@name} value="false" />
      <input
        type="checkbox"
        id={@id}
        name={@name}
        value="true"
        checked={@checked}
        required={@required}
        disabled={@disabled}
        class={["mr-2 rounded", @class]}
        {@rest}
      />
      <label for={@id} class="text-text-primary">
        <%= @label %>
      </label>
    </div>
    <.error :for={msg <- @errors}><%= msg %></.error>
    """
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <div>
      <.label :if={@label} for={@id} required={@required}>
        <%= @label %>
      </.label>
      <select
        id={@id}
        name={@name}
        multiple={@multiple}
        required={@required}
        disabled={@disabled}
        class={["neu-input", @class]}
        {@rest}
      >
        <option :if={@prompt} value=""><%= @prompt %></option>
        <%= Phoenix.HTML.Form.options_for_select(@options, @value) %>
      </select>
      <.error :for={msg <- @errors}><%= msg %></.error>
    </div>
    """
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <div>
      <.label :if={@label} for={@id} required={@required}>
        <%= @label %>
      </.label>
      <textarea
        id={@id}
        name={@name}
        required={@required}
        disabled={@disabled}
        readonly={@readonly}
        placeholder={@placeholder}
        class={["neu-input min-h-[100px] resize-y", @class]}
        {@rest}
      ><%= Phoenix.HTML.Form.normalize_value("textarea", @value) %></textarea>
      <.error :for={msg <- @errors}><%= msg %></.error>
    </div>
    """
  end

  def input(assigns) do
    ~H"""
    <div>
      <.label :if={@label} for={@id} required={@required}>
        <%= @label %>
      </.label>
      <div class="relative">
        <span :if={@left_icon != []} class="absolute left-4 top-1/2 -translate-y-1/2 text-text-muted">
          <%= render_slot(@left_icon) %>
        </span>

        <input
          type={@type}
          name={@name}
          id={@id}
          value={Phoenix.HTML.Form.normalize_value(@type, @value)}
          required={@required}
          disabled={@disabled}
          readonly={@readonly}
          placeholder={@placeholder}
          autocomplete={@autocomplete}
          class={[
            "neu-input",
            @left_icon != [] && "pl-12",
            @right_icon != [] && "pr-12",
            @errors != [] && "border-semantic-error",
            @class
          ]}
          {@rest}
        />

        <span
          :if={@right_icon != []}
          class="absolute right-4 top-1/2 -translate-y-1/2 text-text-muted"
        >
          <%= render_slot(@right_icon) %>
        </span>
      </div>
      <.error :for={msg <- @errors}><%= msg %></.error>
    </div>
    """
  end

  @doc """
  Renders a label.
  """
  attr :for, :string, default: nil
  attr :required, :boolean, default: false
  slot :inner_block, required: true

  def label(assigns) do
    ~H"""
    <label for={@for} class="block mb-2 text-sm font-medium text-text-primary">
      <%= render_slot(@inner_block) %>
      <span :if={@required} class="text-semantic-error ml-1" aria-label="required">*</span>
    </label>
    """
  end

  @doc """
  Generates an error tag for a form field.
  """
  slot :inner_block, required: true

  def error(assigns) do
    ~H"""
    <p class="mt-1 text-sm text-semantic-error" aria-live="polite">
      <%= render_slot(@inner_block) %>
    </p>
    """
  end

  # ============================================
  # Modal Components
  # ============================================

  @doc """
  Renders a modal dialog with neumorphic styling.

  ## Examples

      <.modal id="confirm-modal" on_cancel={JS.navigate(~p"/posts")}>
        <:title>Confirm Action</:title>
        Are you sure you want to continue?
        <:footer>
          <.button phx-click="confirm">Confirm</.button>
        </:footer>
      </.modal>
  """
  attr :id, :string, required: true
  attr :show, :boolean, default: false
  attr :on_cancel, JS, default: %JS{}

  slot :title
  slot :inner_block, required: true
  slot :footer

  def modal(assigns) do
    ~H"""
    <div
      id={@id}
      phx-mounted={@show && show_modal(@id)}
      phx-remove={hide_modal(@id)}
      class="hidden"
      data-modal
    >
      <div id={"#{@id}-overlay"} class="modal-overlay" phx-click={@on_cancel} />

      <div
        id={"#{@id}-container"}
        class="modal-container"
        role="dialog"
        aria-modal="true"
        aria-labelledby={"#{@id}-title"}
        tabindex="-1"
        phx-window-keydown={@on_cancel}
        phx-key="escape"
      >
        <div class="flex items-start justify-between mb-6">
          <h2 :if={@title != []} id={"#{@id}-title"} class="text-2xl font-semibold">
            <%= render_slot(@title) %>
          </h2>

          <button
            type="button"
            class="neu-button-ghost p-2 -mr-2"
            aria-label={gettext("Close")}
            phx-click={@on_cancel}
          >
            <.icon name="hero-x-mark" class="w-5 h-5" />
          </button>
        </div>

        <div id={"#{@id}-content"}>
          <%= render_slot(@inner_block) %>
        </div>

        <div :if={@footer != []} class="mt-8 flex justify-end gap-3">
          <%= render_slot(@footer) %>
        </div>
      </div>
    </div>
    """
  end

  def show_modal(id) when is_binary(id) do
    JS.show(
      to: "##{id}",
      display: "flex",
      transition: {"ease-out duration-300", "opacity-0", "opacity-100"}
    )
    |> JS.show(
      to: "##{id}-container",
      display: "block",
      transition: {"ease-out duration-300", "opacity-0 scale-95", "opacity-100 scale-100"},
      time: 300
    )
    |> JS.add_class("overflow-hidden", to: "body")
    |> JS.focus(to: "##{id}-container")
  end

  def hide_modal(id) do
    JS.hide(
      to: "##{id}-container",
      transition: {"ease-in duration-200", "opacity-100 scale-100", "opacity-0 scale-95"}
    )
    |> JS.hide(
      to: "##{id}",
      transition: {"ease-in duration-200", "opacity-100", "opacity-0"},
      time: 200
    )
    |> JS.remove_class("overflow-hidden", to: "body")
  end

  # ============================================
  # Icon Components
  # ============================================

  @doc """
  Renders a Heroicon.

  ## Examples

      <.icon name="hero-x-mark" />
      <.icon name="hero-arrow-left" class="w-4 h-4" />
  """
  attr :name, :string, required: true
  attr :class, :string, default: "w-5 h-5"
  attr :rest, :global

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span class={[@class]} {@rest}>
      <.dynamic_heroicon name={@name} />
    </span>
    """
  end

  # Placeholder for heroicon implementation
  # In production, use heroicons library
  defp dynamic_heroicon(%{name: "hero-x-mark"} = assigns) do
    ~H"""
    <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke="currentColor">
      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12" />
    </svg>
    """
  end

  defp dynamic_heroicon(%{name: "hero-arrow-left"} = assigns) do
    ~H"""
    <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke="currentColor">
      <path
        stroke-linecap="round"
        stroke-linejoin="round"
        stroke-width="2"
        d="M10 19l-7-7m0 0l7-7m-7 7h18"
      />
    </svg>
    """
  end

  defp dynamic_heroicon(%{name: "hero-check"} = assigns) do
    ~H"""
    <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke="currentColor">
      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7" />
    </svg>
    """
  end

  defp dynamic_heroicon(assigns) do
    ~H"""
    <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke="currentColor">
      <path
        stroke-linecap="round"
        stroke-linejoin="round"
        stroke-width="2"
        d="M12 6v6m0 0v6m0-6h6m-6 0H6"
      />
    </svg>
    """
  end

  # ============================================
  # Badge Components
  # ============================================

  @doc """
  Renders a badge/chip with neumorphic styling.

  ## Examples

      <.badge>Active</.badge>
      <.badge variant="enhancing">Enhancing...</.badge>
      <.badge color="found">FOUND</.badge>
  """
  attr :variant, :string, default: "default", values: ~w(default enhancing)
  attr :color, :string, default: "info", values: ~w(lost found warning info success error)
  attr :class, :string, default: ""

  slot :inner_block, required: true

  def badge(assigns) do
    ~H"""
    <span class={[
      badge_base_class(@variant),
      badge_color_class(@color),
      @class
    ]}>
      <%= render_slot(@inner_block) %>
    </span>
    """
  end

  defp badge_base_class("enhancing"), do: "neu-badge-enhancing"
  defp badge_base_class(_), do: "neu-badge"

  defp badge_color_class("lost"), do: "text-semantic-lost"
  defp badge_color_class("found"), do: "text-semantic-found"
  defp badge_color_class("warning"), do: "text-semantic-warning"
  defp badge_color_class("info"), do: "text-semantic-info"
  defp badge_color_class("success"), do: "text-semantic-success"
  defp badge_color_class("error"), do: "text-semantic-error"
  defp badge_color_class(_), do: ""

  # ============================================
  # Flash Components
  # ============================================

  @doc """
  Renders flash messages.
  """
  attr :id, :string, default: "flash"
  attr :flash, :map, required: true
  attr :kind, :atom, values: [:info, :success, :warning, :error]

  def flash(assigns) do
    ~H"""
    <div
      :if={msg = Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      class={flash_class(@kind)}
      role="alert"
      phx-click={JS.push("lv:clear-flash", value: %{key: @kind})}
      phx-hook="AutoDismiss"
    >
      <div class="flex items-start">
        <div class="flex-1">
          <%= msg %>
        </div>
        <button
          type="button"
          class="ml-4 neu-button-ghost p-1"
          aria-label={gettext("Close")}
          phx-click={JS.push("lv:clear-flash", value: %{key: @kind})}
        >
          <.icon name="hero-x-mark" class="w-4 h-4" />
        </button>
      </div>
    </div>
    """
  end

  defp flash_class(:info), do: "flash-info"
  defp flash_class(:success), do: "flash-success"
  defp flash_class(:warning), do: "flash-warning"
  defp flash_class(:error), do: "flash-error"
  defp flash_class(_), do: "flash-info"

  # ============================================
  # Helper Functions
  # ============================================

  @doc """
  Translates an error message.
  """
  def translate_error({msg, opts}) do
    # You can make use of gettext to translate error messages
    Enum.reduce(opts, msg, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
    end)
  end

  def translate_error(msg) do
    msg
  end

  # ============================================
  # Layout Components
  # ============================================

  @doc """
  Renders the application shell with header, content, and footer slots.

  ## Examples

      <.app_shell current_user_id={@current_user_id}>
        <:header_left>
          <.link navigate={~p"/"}>Findly Now</.link>
        </:header_left>
        <:header_right>
          <.button navigate={~p"/posts/new"}>Create Post</.button>
        </:header_right>
        Main content goes here
      </.app_shell>
  """
  attr :current_user_id, :string, default: nil
  attr :class, :string, default: ""

  slot :header_left
  slot :header_right
  slot :inner_block, required: true
  slot :footer

  def app_shell(assigns) do
    ~H"""
    <div class="flex flex-col min-h-screen">
      <header class="sticky top-0 z-sticky bg-white shadow-neu-1">
        <div class="container">
          <div class="flex-between h-16">
            <div class="flex-start gap-6">
              <%= render_slot(@header_left) %>
            </div>
            <div class="flex-end gap-4">
              <%= render_slot(@header_right) %>
            </div>
          </div>
        </div>
      </header>

      <main class="flex-1 flex flex-col">
        <%= render_slot(@inner_block) %>
      </main>

      <footer :if={@footer != []} class="bg-gray-900 text-white mt-auto">
        <%= render_slot(@footer) %>
      </footer>
    </div>
    """
  end

  @doc """
  Renders a 12-column grid container with responsive behavior.

  ## Examples

      <.page_grid>
        <div class="span-12 md:span-8">Main content</div>
        <div class="span-12 md:span-4">Sidebar</div>
      </.page_grid>
  """
  attr :class, :string, default: ""
  slot :inner_block, required: true

  def page_grid(assigns) do
    ~H"""
    <div class={["container", @class]}>
      <div class="grid-12">
        <%= render_slot(@inner_block) %>
      </div>
    </div>
    """
  end

  @doc """
  Renders a toolbar with title and actions.

  ## Examples

      <.toolbar title="Browse Posts" sticky>
        <:actions>
          <.button navigate={~p"/posts/new"}>Create Post</.button>
        </:actions>
      </.toolbar>
  """
  attr :title, :string, required: true
  attr :sticky, :boolean, default: false
  attr :class, :string, default: ""

  slot :actions

  def toolbar(assigns) do
    ~H"""
    <div class={[
      "flex-between py-4 px-6 bg-bg-elev rounded-2xl shadow-neu-1",
      @sticky && "sticky top-20 z-sticky",
      @class
    ]}>
      <h2 class="text-2xl font-bold text-text-strong">
        <%= @title %>
      </h2>
      <div :if={@actions != []} class="flex-end gap-3">
        <%= render_slot(@actions) %>
      </div>
    </div>
    """
  end

  @doc """
  Renders an empty state with icon, title, description, and optional action.

  ## Examples

      <.empty_state icon="🔍" title="No posts found" description="Try adjusting your filters">
        <:action>
          <.button navigate={~p"/posts/new"}>Create Post</.button>
        </:action>
      </.empty_state>
  """
  attr :icon, :string, required: true
  attr :title, :string, required: true
  attr :description, :string, default: nil
  attr :class, :string, default: ""

  slot :action

  def empty_state(assigns) do
    ~H"""
    <div class={["flex-1 flex-center", @class]}>
      <div class="text-center max-w-md">
        <div class="text-6xl sm:text-7xl mb-6">
          <%= @icon %>
        </div>
        <h3 class="text-2xl sm:text-3xl font-bold text-text-strong mb-3">
          <%= @title %>
        </h3>
        <p :if={@description} class="text-muted mb-8 text-base sm:text-lg">
          <%= @description %>
        </p>
        <div :if={@action != []}>
          <%= render_slot(@action) %>
        </div>
      </div>
    </div>
    """
  end

  @doc """
  Renders an inline alert with various severity levels.

  ## Examples

      <.alert type="success">Post created successfully!</.alert>
      <.alert type="error">Failed to save changes.</.alert>
      <.alert type="warning" dismissible>Low storage space.</.alert>
  """
  attr :type, :string, default: "info", values: ~w(info success warning error)
  attr :dismissible, :boolean, default: false
  attr :class, :string, default: ""

  slot :inner_block, required: true

  def alert(assigns) do
    ~H"""
    <div
      class={[
        "flex items-start gap-3 p-4 rounded-xl border-2",
        alert_class(@type),
        @class
      ]}
      role="alert"
    >
      <div class="flex-1">
        <%= render_slot(@inner_block) %>
      </div>
      <button
        :if={@dismissible}
        type="button"
        class="flex-shrink-0 text-current opacity-70 hover:opacity-100"
        aria-label="Dismiss"
        phx-click={JS.hide(to: "##{@id || "alert"}")}
      >
        <.icon name="hero-x-mark" class="w-4 h-4" />
      </button>
    </div>
    """
  end

  defp alert_class("success"),
    do: "bg-success-bg text-success border-success"

  defp alert_class("error"),
    do: "bg-error-bg text-error border-error"

  defp alert_class("warning"),
    do: "bg-warning-bg text-warning border-warning"

  defp alert_class("info"),
    do: "bg-info-bg text-info border-info"

  @doc """
  Renders a small tag/chip for AI-generated tags.

  ## Examples

      <.tag>dog</.tag>
      <.tag removable phx-click="remove_tag" phx-value-tag="cat">cat</.tag>
  """
  attr :removable, :boolean, default: false
  attr :class, :string, default: ""
  attr :rest, :global, include: ~w(phx-click phx-value-tag)

  slot :inner_block, required: true

  def tag(assigns) do
    ~H"""
    <span
      class={[
        "inline-flex items-center gap-1 px-3 py-1 text-xs font-medium rounded-pill",
        "bg-bg-elev text-text shadow-neu-inset",
        @class
      ]}
      {@rest}
    >
      <%= render_slot(@inner_block) %>
      <button
        :if={@removable}
        type="button"
        class="ml-1 hover:text-error transition-colors"
        aria-label="Remove tag"
      >
        <.icon name="hero-x-mark" class="w-3 h-3" />
      </button>
    </span>
    """
  end

  @doc """
  Renders a file upload component with preview grid.

  ## Examples

      <.file_upload
        id="media-upload"
        label="Upload Photos & Videos"
        accept="image/*,video/*"
        max_files={10}
        phx-change="upload_change"
      />
  """
  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :accept, :string, default: "image/*,video/*"
  attr :max_files, :integer, default: 10
  attr :uploaded_files, :list, default: []
  attr :class, :string, default: ""
  attr :rest, :global, include: ~w(phx-change phx-drop-target)

  def file_upload(assigns) do
    ~H"""
    <div class={@class}>
      <label for={@id} class="block mb-2 text-sm font-medium text-text-strong">
        <%= @label %>
      </label>

      <div class="neumorphic-card p-6">
        <div class="border-2 border-dashed border-border rounded-xl p-8 text-center hover:border-primary transition-colors cursor-pointer">
          <input
            type="file"
            id={@id}
            name={@id}
            accept={@accept}
            multiple={@max_files > 1}
            class="sr-only"
            {@rest}
          />
          <label for={@id} class="cursor-pointer">
            <div class="text-4xl mb-3">📁</div>
            <p class="text-text-strong font-medium mb-1">
              Click to upload or drag and drop
            </p>
            <p class="text-sm text-muted">
              Max <%= @max_files %> files (<%= @accept %>)
            </p>
          </label>
        </div>

        <div :if={@uploaded_files != []} class="mt-6">
          <div class="masonry-grid">
            <div
              :for={file <- @uploaded_files}
              class="relative neumorphic-card overflow-hidden aspect-square"
            >
              <img
                :if={file.type == "image"}
                src={file.url}
                alt=""
                class="w-full h-full object-cover"
              />
              <video :if={file.type == "video"} src={file.url} class="w-full h-full object-cover" />
              <button
                type="button"
                class="absolute top-2 right-2 p-1 rounded-full bg-error text-white shadow-neu-2"
                phx-click="remove_file"
                phx-value-id={file.id}
                aria-label="Remove file"
              >
                <.icon name="hero-x-mark" class="w-4 h-4" />
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
    """
  end
end
