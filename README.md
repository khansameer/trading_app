# Professional Indian Stock Trading Application (Flutter)

A high-performance, production-grade mobile trading application built with **Flutter**, **Riverpod**, **GoRouter**, **Hive local persistence**, and **Material 3**.

> [!NOTE]
> **Disclaimer**: This application is a simulated trading environment created for a Senior Flutter Developer Technical Assignment. It does not connect to real stock exchanges (NSE/BSE) or execute transactions with real money.

---

## 🚀 Key Features

### 1. Watchlist Management
- **Multi-Watchlist Support**: Create, rename, and delete custom watchlists (e.g., "Main Watchlist", "Banking & Financials").
- **Stock Picker**: Add any of the 10 master stocks to watchlists with search filtering and duplicate prevention.
- **Drag-and-Drop Reordering**: Smooth stock reordering using `ReorderableListView.builder` without interrupting live price subscriptions.
- **Persistent Storage**: Watchlist order and composition are persisted locally via Hive and restored on application restart.

### 2. Real-Time Market Price Engine
- **Centralized Data Stream**: `MockMarketDataService` continuously streams randomized, realistic price movements for all 10 master stocks.
- **Visual Tick Indicators**: Green flash on price increase and red flash on price decrease with smooth animations.
- **High-Frequency Stress Test Mode**: Toggle between standard rate (~10 ticks/second total) and stress-test mode (**50+ ticks/second**) in the Profile tab to demonstrate high throughput UI performance without dropped frames or memory leaks.

### 3. Buy/Sell Trading Ticket
- **Pre-filled Order Form**: Pre-populates stock details upon tapping any stock in Watchlists, Market, or Portfolio.
- **Live Calculations**: Estimated order value (`Quantity × LTP`) updates dynamically as quantity or market price changes.
- **Validations**:
  - Valid positive integer quantity check.
  - Wallet balance check for Buy orders.
  - Holdings quantity check for Sell orders.
  - Double-submission prevention.
- **Execution Logic**:
  - **Buy**: Deducts cash balance, calculates weighted average purchase price on repeat purchases:  
    $$\text{New Avg Price} = \frac{(\text{Old Qty} \times \text{Old Avg}) + (\text{Buy Qty} \times \text{Buy Price})}{\text{Total Qty}}$$
  - **Sell**: Credits cash balance, reduces or deletes holding when quantity reaches zero.
  - Records full transaction audit trail in Order History.

### 4. Portfolio & Holdings Dashboard
- **Summary Banner**: Real-time aggregate values for Total Invested, Current Portfolio Value, Overall P&L amount, and P&L percentage.
- **Live P&L Updates**: Holdings cards update dynamically in real time as market prices tick.
- **Flexible Sorting**: Sort holdings by P&L (High to Low / Low to High), Symbol (A-Z), or Current Value.

### 5. Order History & Audit Log
- Filter executed orders by **All**, **Buy**, or **Sell**.
- Displays order ID, stock symbol, side, execution price, total order value, timestamp, and status.

### 6. Financial Precision & Money Strategy
- **Zero Floating-Point Drift**: All currency calculations are executed using integer **paise** ($1\text{ Rupee} = 100\text{ Paise}$) via a custom immutable `Money` value object.
- Formatted standard Indian currency representation (e.g. `₹1,00,000.00`).

---

## 🛠️ Technology Stack

- **Flutter**: Latest Stable Channel
- **Dart**: Latest Stable SDK
- **State Management**: `flutter_riverpod` (v2.6)
- **Routing**: `go_router` (v14.8) with `StatefulShellRoute.indexedStack`
- **Local Persistence**: `hive` & `hive_flutter`
- **Charts**: `fl_chart` (v0.68)
- **Currency & Formatting**: `intl`
- **UI Design**: Material 3 (Light & Dark Theme support)

---

## 📁 Project Architecture

Feature-first Clean Architecture structure:

```text
lib/
├── main.dart                      # App entry point & Hive initialization
├── app/
│   ├── main_scaffold.dart          # Bottom navigation bar container
├── core/
│   ├── money/
│   │   └── money.dart             # Immutable Money value object (Integer Paise)
│   ├── navigation/
│   │   └── app_router.dart        # GoRouter navigation configuration
│   ├── theme/
│   │   └── app_theme.dart         # Material 3 light & dark theme definitions
│   └── widgets/
│       └── stock_row_tile.dart    # Reusable stock list item with flash animations
├── data/
│   └── local_storage/
│       └── hive_storage_service.dart # Hive boxes for watchlists, holdings, orders, wallet
├── domain/
│   └── models/
│       ├── stock_model.dart       # Master Stock model (10 Indian Stocks)
│       ├── watchlist_model.dart   # Watchlist domain model
│       ├── holding_model.dart     # Portfolio Holding domain model
│       └── order_model.dart       # Executed Order domain model
├── features/
│   ├── watchlist/                 # Watchlist management feature
│   ├── market/                    # Real-time market feed & sparklines
│   ├── trading/                   # Buy/Sell trading ticket
│   ├── portfolio/                 # Portfolio & holdings dashboard
│   ├── orders/                    # Order history log
│   └── profile/                   # App preferences & stress test controls
└── providers/
    └── providers.dart             # Centralized Riverpod state providers
```

---

## 📈 Stock Master Data

The app handles the 10 mandated Indian blue-chip stocks:

| Symbol | Company Name | Starting Price |
| :--- | :--- | :--- |
| **RELIANCE** | Reliance Industries Ltd. | ₹2,450.00 |
| **TCS** | Tata Consultancy Services Ltd. | ₹3,850.00 |
| **INFY** | Infosys Limited | ₹1,520.00 |
| **HDFCBANK** | HDFC Bank Limited | ₹1,440.00 |
| **ICICIBANK** | ICICI Bank Limited | ₹1,080.00 |
| **SBIN** | State Bank of India | ₹750.00 |
| **ITC** | ITC Limited | ₹430.00 |
| **LT** | Larsen & Toubro Ltd. | ₹3,600.00 |
| **BHARTIARTL** | Bharti Airtel Limited | ₹1,210.00 |
| **AXISBANK** | Axis Bank Limited | ₹1,120.00 |

---

## 💻 Installation & Setup

1. **Clone the repository**:
   ```bash
   git clone <repository_url>
   cd tradingapp
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run static analysis**:
   ```bash
   flutter analyze
   ```

4. **Run automated tests**:
   ```bash
   flutter test
   ```

5. **Launch the application**:
   ```bash
   flutter run
   ```

---

## 🧪 Testing Suite

The application includes automated unit, widget, and high-frequency stress tests:

- **Money Precision Tests** (`test/unit/money_test.dart`): Verifies integer paise conversions, arithmetic, and formatting.
- **Stock Model Tests** (`test/unit/stock_model_test.dart`): Verifies master stock calculations.
- **Portfolio Math Tests** (`test/unit/portfolio_calculator_test.dart`): Verifies weighted average purchase price and P&L calculations.
- **Market Feed Stress Test** (`test/stress/market_data_stress_test.dart`): Validates streaming of 50+ ticks per second.

Run tests using:
```bash
flutter test
```

---

## 🎥 Assignment Walkthrough Checklist

Use this checklist when recording your interview submission video:

- [ ] **Tab Navigation**: Show switching between Watchlist, Market, Portfolio, Orders, and Profile.
- [ ] **Watchlist Operations**: Create a new watchlist, rename it, add a stock via modal, reorder stocks using drag handle, and remove a stock.
- [ ] **Real-Time Ticks**: Highlight price updates with green/red flash animations.
- [ ] **Buy Order**: Tap a stock to open Trading Ticket, adjust quantity, verify live order estimate, submit order, and verify cash balance deduction.
- [ ] **Portfolio**: Show newly bought stock in Holdings with live P&L and sorting options.
- [ ] **Sell Order**: Execute a Sell order, verify holding reduction and wallet cash balance increase.
- [ ] **Order History**: View the executed Buy and Sell orders in the Orders tab with filtering.
- [ ] **Stress Test**: Go to Profile tab, enable High-Frequency Stress Test Mode (50+ ticks/sec), and demonstrate smooth UI performance.
