# Figma Bridge

A Flutter Web tool that acts as a semantic bridge between Figma designs and your Flutter app. Instead of generating static, hardcoded widget code, Figma Bridge produces **theme-aware, responsive Flutter code** that references your existing `Theme.of(context)` and respects your app shell.

---

## The Problem It Solves

Standard Figma-to-Flutter export tools (native export, Figma MCP) generate pixel-faithful but context-blind code:

- Colors are hardcoded: `Color(0xFF6750A4)` instead of `Theme.of(context).colorScheme.primary`
- Text styles are hardcoded: `TextStyle(fontSize: 24)` instead of `Theme.of(context).textTheme.headlineMedium`
- Sizes are fixed pixels instead of responsive values
- The output includes AppBar, BottomNav, and other shell widgets you already have globally — causing duplicates

Figma Bridge fixes all of this by knowing your project's context before it generates any code.

---

## How It Works — Step by Step

### Step 1 — Configure Your Figma Token

Go to **Settings → Figma API Token**.

1. Open Figma → click your avatar (top right) → **Settings → Security**
2. Under **Personal Access Tokens**, click **Generate new token**
3. Copy the token and paste it into Figma Bridge
4. Click **Validate & Save** — the tool will confirm your identity by calling the Figma API

Your token is stored locally in your browser via `SharedPreferences`. It never leaves your machine except to call the Figma API directly.

---

### Step 2 — Configure Your App Shell

Go to **Settings → App Shell Configuration**.

Tell Figma Bridge what your app already provides globally so it won't regenerate those widgets inside the screen body:

| Toggle | What it means |
|---|---|
| Has AppBar | Your Scaffold already has an AppBar — don't include one in the output |
| Has Bottom Navigation Bar | Your shell has a BottomNavigationBar — exclude it from the frame body |
| Has Drawer | Your shell has a Drawer |
| Has FAB | Your shell has a FloatingActionButton |

You can also list your **Bottom Nav tab names** (e.g. Home, Search, Profile, Settings) so the generator understands the navigation context.

#### Responsive Strategy

Choose how sizes are calculated in the output:

| Strategy | Behaviour |
|---|---|
| **MediaQuery** | All sizes use `MediaQuery.of(context).size` proportional values |
| **LayoutBuilder** | Wraps the body in a `LayoutBuilder` and uses `constraints.maxWidth/maxHeight` |
| **Mixed** (recommended) | Full-width containers use `double.infinity`, small elements use proportional values, fixed heights for small items |

---

### Step 3 — Configure Theme Mappings

Go to **Settings → Theme Mappings**.

This is the core semantic mapping. You tell Figma Bridge what each Figma color hex and text style name maps to in your Material 3 theme.

#### Color Mappings

Example:

| Figma Hex | Flutter Theme Reference |
|---|---|
| `#6750A4` | `colorScheme.primary` |
| `#FFFFFF` | `colorScheme.onPrimary` |
| `#F4EFF4` | `colorScheme.surface` |

When the generator encounters `#6750A4` in a Figma node, it outputs `Theme.of(context).colorScheme.primary` instead of `Color(0xFF6750A4)`.

The tool ships with the **default Material 3 baseline color mappings** pre-loaded. You only need to add or adjust them to match your custom seed color values.

#### Text Style Mappings

Example:

| Figma Style Name | Flutter Theme Reference |
|---|---|
| `Headline Large` | `textTheme.headlineLarge` |
| `Body Medium` | `textTheme.bodyMedium` |
| `Label Small` | `textTheme.labelSmall` |

The Figma style name should match exactly what you named the text style in your Figma file's local styles panel. All 15 Material 3 text styles are pre-loaded by default.

If a style name is not found in the mappings, the generator falls back to guessing by font size and adds a `// TODO: map to theme` comment so you can find and fix it easily.

---

### Step 4 — Load Your Figma File

Go to the **Generator** screen.

1. Copy the URL of your Figma file or a specific frame directly from the browser address bar:
   - File URL: `https://www.figma.com/design/ABC123/MyApp`
   - Frame URL: `https://www.figma.com/design/ABC123/MyApp?node-id=1-23`
2. Paste it into the **Figma Frame URL** field
3. Click **Load File**

Figma Bridge calls the Figma REST API to fetch your file structure. It lists all pages and all top-level frames within each page in the **Select Frame** panel on the left.

---

### Step 5 — Select a Frame

In the **Select Frame** panel, click the frame you want to convert.

- If your file has multiple pages, they appear as expandable sections
- Clicking a frame highlights it and sets it as the generation target
- If your URL already contained a `?node-id=` parameter, that frame is pre-selected automatically

---

### Step 6 — Set the Screen Name

Type a name in the **Widget Class Name** field (e.g. `Home`).

The generator will create a class named `HomeScreen` in the output file. The suggested export filename will be `home_screen.dart`.

---

### Step 7 — Generate Code

Click **Generate Code**.

Figma Bridge:

1. Fetches the full node tree of the selected frame from the Figma API
2. Walks every node recursively
3. For each node:
   - Looks up its fill color in your color mappings → emits a `colorScheme` reference
   - Looks up its text style in your text style mappings → emits a `textTheme` reference
   - Checks if it is an auto-layout frame → emits a `Row` or `Column` with correct alignment
   - Checks if it is a stack layout → emits a `Stack`
   - Applies your responsive strategy to all size values
4. Wraps the body in a `Scaffold` only if your shell config has AppBar or BottomNav enabled — otherwise returns the widget tree directly
5. Outputs a complete, single-file `StatelessWidget`

The generated code appears in the **code preview panel** on the right with Dart syntax highlighting.

---

### Step 8 — Export the Code

Two options are available in the top-right toolbar:

| Button | Action |
|---|---|
| Copy icon | Copies the full generated code to your clipboard instantly |
| Save icon | Opens a file save dialog — navigate to your Flutter project's `lib/screens/` folder and save directly |

After saving, the file is ready to drop into your project. You only need to:
- Add it to your router
- Connect it to real data (the generator outputs placeholder text from the Figma design)

---

## Project File Structure

```
lib/
├── core/
│   ├── constants/        # App-wide constants and SharedPreferences keys
│   └── theme/            # Material 3 theme definition for Figma Bridge itself
├── models/
│   ├── app_shell_config  # Shell config data model
│   ├── figma_node        # Figma API node tree data model
│   └── theme_mapping     # Color + text style mapping models
├── providers/
│   └── app_provider      # Central state management (Provider)
├── screens/
│   ├── generator/        # Generator screen + frame picker panel
│   ├── home/             # App shell with NavigationRail
│   └── settings/         # Settings screen (token, shell, mappings, theme)
├── services/
│   ├── code_generator    # Core: walks Figma node tree, emits Flutter code
│   ├── export_service    # File save dialog (FilePicker)
│   ├── figma_service     # Figma REST API client
│   ├── settings_service  # SharedPreferences read/write
│   └── token_mapper      # Maps Figma values → theme references
└── widgets/
    └── common/           # Reusable UI widgets (SectionCard)
```

---

## Running the App

```bash
# Get dependencies
flutter pub get

# Run in Chrome
flutter run -d chrome

# Build for web hosting
flutter build web
```

---

## Tips for Best Results

- **Name your Figma local styles** using Material 3 names (`Body Medium`, `Headline Large`, etc.) — this means zero manual mapping needed
- **Use a consistent color palette** in Figma (ideally generated from Material Theme Builder) so all hex values match your seed color exactly
- **Annotate shell elements** in Figma with a note like "AppBar — global shell" so you remember not to include them in the frame body
- **Set your app shell config once** — it persists across sessions so you configure it once per project
- Any node the generator cannot fully translate gets a `// TODO:` comment so nothing is silently dropped
