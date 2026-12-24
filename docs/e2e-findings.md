# What the e2e suite found in the POS app

This list was made while the end-to-end UI suite was being built (see
[e2e.md](e2e.md)) and kept while the faults were fixed. It is as of
2026-11-26 (pos-app branch `feature/ux-findings`), run against pos-api
`28cbb3e` on the local stack.

The **Fixed** table first: each finding, the commit that fixed it, and the
test that now guards it. Then **what remains**, most serious first: the
server follow-ups (each with the test that will prove it), the open app
findings, the owner's questions, the screens with no way in, and the
features no automated test drives yet. The detailed records of every
finding (what a user saw, where, the effect) follow under "The findings in
detail".

An open item is pinned by a skipped test where one can state it: it is
marked `skip:` with a `FINDING` comment, states what a user expects, and
fails until the app is fixed. To act on one: fix the app, unskip the named
test, change the running test's "asserted as the app behaves" line next to
it, and run it (`tools/e2e/run.sh local <file>`, or `fvm flutter test
<file>` for a widget test).

"Observed" means a test run showed it. "Read in code" means it was found by
reading the code and no test exercises it. Paths are under
`packages/applications/pos/lib/`, except those starting `libraries/` or
`features/`, which are under `packages/`. pos-api paths are under
`pos-api/app/`.

## What a user now sees differently

The fixes are meant to leave the app as it was except where it was wrong,
but some change what a sighted user sees:

- A cancelled bill stays in รายการขาย marked `ยกเลิกแล้ว`, its amount struck
  through, and the day's ยอดรวม leaves it out; a cancelled bill line is
  marked the same way and offers no action (#1, #2).
- A sale says `ขายสำเร็จ เลขที่บิล <code>`; a bill row shows its number above
  its time; the bill labels are Thai (ยอดรวม, ต้นทุน, กำไร) (#26). The
  category, supplier, shop profile and lot edit forms' buttons read บันทึก /
  เพิ่ม instead of Update / Add, and the category form's checkbox
  ต้องระบุลูกค้าเมื่อขาย (Task 6).
- Success bars close by themselves after 4 s (#11).
- The customer list and the receipt line's product picker have a search
  field (#25).
- The product's stock tab has a ล็อต column, and on a phone its row scrolls
  sideways with a visible scrollbar (#15, Task 4).
- On every cart the app builds today (309-400 px wide) a cart line puts its
  quantity buttons on a row of their own under the name, unit and price
  (#29); from 440 px the one-row line is unchanged.
- On a phone the bills list's filter chips wrap under each other (Task 6).
- Deleting a product with stock asks first, naming the stock (#6).
- With no shop profile, ร้านค้าของฉัน shows an empty form and a hint, not an
  error (#14).
- A receipt row no longer ripples on a press that did nothing; the number
  and return dialogs scroll on a phone held sideways; the payment dialog's
  amount boxes grow with a larger system text size (Task 4/5).
- Icon buttons have tooltips (a name shown on hover or long-press) (#23).

## Fixed

| # | Finding | Commit(s) | Guarded by |
|---|---|---|---|
| 1 | a cancelled bill stayed in the list, unmarked, and in the day's total | `dd32ef5` | `selling_test.dart` "a cancelled bill is marked and not counted"; `order_view_model_test.dart`, `order_list_tile_test.dart`; Maestro `bill_cancel_return` |
| 2 | a cancelled line stayed counted and actionable on the bill detail | `08c04e1`, `09f2abc`, `2d9e3f9`, `4c7990d`, `ee8131a` | `selling_test.dart` "a cancelled line is marked, not counted, and offers nothing"; `order_detail_view_model_test.dart`, `order_line_tile_test.dart` |
| 3 | editing a customer reset its type | `1b4e327` | `customer_test.dart` "editing only the phone keeps the customer type"; `customer_edit_page_test.dart` |
| 4 | the selling grid kept the stock from before a sale | `1e6720d`, `ebd3e0a`, `aa8d03c`, `4a5e002` | `selling_test.dart` "after a sale the grid shows the new stock"; `product_search_reload_test.dart` |
| 5 | no one got the bills date-range dropdown | `6bc7b61`, `f4cc4f1` | `navigation_test.dart` "an admin can choose the date range of the bills"; `order_view_model_test.dart` |
| 6 | (app side) a product with stock was deleted without a question | `07e3f0f` | `product_edit_test.dart` "a product can be deleted and no longer sells"; `product_delete_question_test.dart`; Maestro `product_add_delete` |
| 7 | (app side) a removed customer stayed listed | `1a909da` | `customer_test.dart` "a removed customer is no longer listed"; `customers_view_model_test.dart`; Maestro `customer` |
| 8 | (app side) a deleted draft receipt stayed listed | `1a909da` | `stock_in_test.dart` "a deleted draft receive is no longer listed"; `receives_view_model_test.dart` |
| 9 | (app side) a stock count line was titled with a product id | `1b7ddba`, `29aac43` | `stock_count_test.dart` "the stock count detail names the counted product"; `stock_count_detail_line_test.dart`; Maestro `stock_count` |
| 10, 22 | a wrong password read "session expired" | `ef233bb` | `auth_test.dart`; Maestro `auth` |
| 11 | success bars never closed | `96dcfdf` | `stock_in_test.dart` "the receipt page success snackbar closes on its own"; design_system `snack_bar_test.dart` |
| 12 | a success bar's Clear failed once its screen was gone | `96dcfdf` | design_system `snack_bar_test.dart` "Clear on a success bar works after its screen was closed"; `stock_count_test.dart` "an earlier screen's success bar closes by itself on the stock count, with no error" (renamed in Task 6: it presses Clear only if the bar still shows) |
| 13 | the wide customer list did not reload after a change | `8db713e` | `customer_test.dart` "a new customer appears in the list without leaving the page"; `customer_page_test.dart` |
| 14 | ร้านค้าของฉัน greeted a new shop with an error | `e015462`, `5207fae` | `navigation_test.dart`; `supplier_info_view_model_test.dart` |
| 15 | the stock tab showed no lot number | `a1844b0`, `07273cb`, `b8415b5` | `stock_in_test.dart` "the stock tab shows the received lot number"; `product_stock_card_test.dart` |
| 17 | the receipt's supplier picker overflowed | `f5009a4` | `stock_in_test.dart` "the receipt page shows the chosen supplier without overflow"; `receive_supplier_picker_test.dart` |
| 18 | the quantity dialog overflowed | `b349fbf`, `cfffa29` | `selling_test.dart` "the quantity and payment dialogs fit their text"; `quantity_dialog_layout_test.dart`; the layout sweep |
| 19 | the payment dialog overflowed | `849382e`, `e4fcf33` | the same E2E test; `payment_dialog_layout_test.dart` |
| 20 | in a debug build the HTTP log printed every header (`Authorization` included) and whole bodies: sign-in passwords, tokens (now only method, address, status and body size; the logger is not installed in release builds) | (this branch) | common `http_logging_interceptor_test.dart` "a sign-in is logged without its token or password" |
| 21 | the first screen was built twice at start (two splash pages, then two sign-in pages) | `c933544` (`RouterApp.generateInitialRoutes` builds the one starting route) | `navigation_back_test.dart` (reloads through `generateInitialRoutes`) |
| 23 | controls with no accessible name | `50f7ad4`, `f14f3f9`, `890ebca`, `e0122d3`, `75bd0f1` | `accessibility_walk_test.dart` (every tappable named, in Thai, its own node offering the tap, no two alike; a product in two units; the จัดการ screens, the product detail's tabs) |
| 24 | on the web, text beside a control did not reach assistive technology | `b54e876`, `47a1617`, `64af908`, `d62d423`, `fd801a7`, `05adb1f`, `48c70e2`, `8e9b079`, `2df848a`, `4ce1969` | `text_beside_controls_semantics_test.dart`, `bill_summary_test.dart`, `readable_tab_test.dart`, `readable_option_test.dart`, `stock_direction_toggle_test.dart`, design_system `title_semantics_test.dart`, `dropdown_input_semantics_test.dart`; every Maestro flow on the web |
| 25 | choosing a customer or a receipt's product meant scrolling everything | `b4a912e`, `3bb640d`, `8768f5f` | `customer_test.dart`; Maestro `customer`, `receive_stock`, `stock_count` |
| 26 | no bill number after a sale; bills told apart only by time; English bill labels | `9cfa7fe` | `selling_test.dart` "a cash sale of 3 with exact payment succeeds and takes 3 from stock"; `cart_page_sale_test.dart` "a sale says it is done and names its bill"; Maestro `sell_and_bill` |
| 27 | the products screen's menu button under the status bar | `cd9579f` | design_system `app_shell_safe_area_test.dart` |
| 28 | the stock quantity dialog overflowed | `994ad59` | `layout_sweep_test.dart` "the stock quantity dialog lays out without overflow" |
| 29 | a cart line had no room for its product name on a 309-400 px cart | `98d1d1b`, `4fa1a2a` | `cart_order_item_layout_test.dart` (309, 340, 400: the whole name, every button named and tapped; 480: one row); the walk at 360×640 |
| 30 | the bills list's filter chips, date range and date were English only (now ทั้งหมด / หน้าร้าน / ออนไลน์, วันนี้ …, `26 พ.ย.`; English kept for the en locale) | `3c9d410` | `accessibility_walk_test.dart` "every control on the bills list, for an admin has its own name" (the finding-30 tolerance is gone); `test/localizations/language_dates_test.dart`; `navigation_test.dart`, `selling_test.dart` (the chips by their Thai names) |
| 31 | success bars were English (`Add success`, `Update <name> success`, …): now เพิ่มสำเร็จ, บันทึกสำเร็จ, `เพิ่ม <name> สำเร็จ`, `บันทึก <name> สำเร็จ` through Languages (English kept for en); the scanner's camera refusal too | `28a7f3f` | `test/architecture/snack_bars_speak_thai_test.dart` (no bar's text is an English literal in `lib/presentation`); `stock_in_test.dart` (`เพิ่มสำเร็จ`, `เพิ่ม <name> สำเร็จ`); Maestro `receive_stock` (waits for `บันทึกสำเร็จ` to go) |
| 32 | the snack bar's `Clear` and the error bar's `Error: ` were English (now `ปิด` and `ข้อผิดพลาด: `, in design_system's `CustomSnackBar`, shared with sm and um) | `abe7e1c` | design_system `snack_bar_test.dart` "an error bar with an action stays until it is cleared", "ปิด on a success bar works after its screen was closed"; `selling_test.dart`, `product_edit_test.dart`, `stock_count_test.dart` (read `ข้อผิดพลาด: …`) |
| — | the web's focus after paying went nowhere (Edge run) | `7637fe2` | `cart_page_sale_test.dart`; Maestro `sell_and_bill` (web) |
| — | (Task 6) on a 360 px phone the bills list's header overflowed by 156 px | `54c204e` | `layout_sweep_test.dart` "the bills list, for an admin lays out without overflow" |
| 33 | found by `manage_lists_test.dart` the first time the lists could be opened: adding or editing a category crashed the app (`type 'Null' is not a subtype of type 'String'`, pos-api answered no `description`), and pos-api dropped `description` and `requireCustomerOrder`, so ต้องระบุลูกค้าเมื่อขาย never held and the sale's compliance check never ran | app-devper/pos-api#58 (stores both); the app maps a category without them | `manage_lists_test.dart` "a category is added, listed, renamed and deleted"; `category_repository_impl_test.dart`; pos-api `category_mongo_test.go` |
| 34 | found by `manage_lists_test.dart`: a deleted supplier stayed in the suppliers list and in a receipt's supplier picker (pos-api's delete only marks it `INACTIVE` and keeps listing it) | the app leaves deleted suppliers out, and a receipt keeps its stored one | `manage_lists_test.dart` "a supplier is added, listed, changed and deleted" (the list); `receive_manage_view_model_test.dart` "deleted suppliers on the picker"; `supplier_test.dart`, `supplier_mapper_test.dart`, `suppliers_view_model_test.dart` |
| 35 | found in review of #34: the shop's own profile (ร้านค้าของฉัน, stored in pos-api's suppliers collection by its clientId) was listed as a supplier, to pick on a receipt, edit and delete | app-devper/pos-api#58 (`GET /suppliers` leaves it out) | pos-api `supplier_list_mongo_test.go` |
| 36 | after #33: products still chose from the 9 categories built into the app, so a category added under ประเภทสินค้า could not be given to a product, and ต้องระบุลูกค้าเมื่อขาย was checked by nothing at checkout | app-devper/pos-api#59 (a Client with no categories gets the 9 built-in ones); the app's product forms, list, detail and selling grid use the server's categories (built-in ones when it cannot be reached), and checkout refuses a sale with no customer when a line's category needs one | `category_customer_test.dart`; `checkout_sale_use_case_test.dart` "a category whose sale needs a customer"; `category_catalogue_test.dart`; pos-api `category_mongo_test.go` |
| 37 | found by `stock_lots_test.dart`, the first test to drive the stock tab's lots: ปรับจำนวนคงเหลือ confirmed with nothing typed set the lot to 0 | nothing typed sends nothing | `product_stock_dialogs_test.dart` "confirming with nothing typed changes nothing" |
| 38 | same: ปรับจำนวนคงเหลือ took 3 digits and dropped the rest without a word, so 1200 typed was saved as 120 (a lot is received up to 9999) | it takes 4 digits, as the lot form does | `product_stock_dialogs_test.dart` "takes as many digits as a lot can be received with" |
| 39 | same: จัดเรียงสต็อก named a lot only by its import date and what it held, so two lots received the same day differed by their quantity alone; its prices read `Cost:` / `Price:` | each row starts `ล็อต <number> ·`; `ต้นทุน ฿… · ราคาขาย ฿…` | `product_stock_dialogs_test.dart`; `stock_lots_test.dart` |
| 40 | same: จัดเรียงสต็อก sorted and reordered the stock tab's own list, so the tab could show an order that was never saved | it works on a copy | `product_stock_dialogs_test.dart` "leaves the stock tab's own list as it was" |
| 41 | found writing `units_test.dart`: no screen added a unit. The unit form could, but only the units tab's แก้ไข opened it, on a unit that already existed (since the first commit) | the หน่วยนับ tab has `เพิ่มหน่วยนับ` | `units_test.dart` |
| 42 | same: the form sent a new unit's selling price as 0, and pos-api refuses that as missing (`CreateProductUnit.Price … required`), so a unit could not have been added even from there | the add form asks for ราคาขายต่อหน่วย; pos-api creates the unit and its ลูกค้าทั่วไป price in one transaction | `product_unit_widget_test.dart` "a new unit is saved with its selling price"; `units_test.dart` |
| 43 | same: a line whose unit has no price at all (no price list, no lot price) rang up at ฿0.00 and the sale was recorded; so did a ลูกค้าทั่วไป sale of a product priced only by its lots | checkout refuses it: `ยังไม่ได้ตั้งราคาขาย <product> (<unit>)` | `checkout_sale_use_case_test.dart` "a line whose unit has no selling price is refused, naming it" |
| 44 | same: the main unit's name, and the size of a unit holding stock, could be typed over; pos-api then refused in English (`the main Unit of a Product keeps its name and size…`, `a Unit that has Stock keeps its size`) | the form makes them read-only and hides the main unit's delete. pos-api also fixes the size of a unit with lots in another branch, or with an oversold bill still standing, which the app cannot see: those still get the English refusal (question 7) | `product_unit_widget_test.dart`; `units_test.dart` |
| 45 | found writing `cart_customer_test.dart`: a customer added from the cart (ข้อมูลลูกค้า → เพิ่มลูกค้า) was saved, but the picker stayed open and the cart had no customer: the cashier had to find the new customer in the list and pick them | the customer just added goes on the cart and the picker closes with the form | `cart_add_customer_test.dart`; `cart_customer_test.dart` |
| 46 | seen writing `receipt_lines_test.dart`: a supplier added from a new receipt's picker is offered on return, but the receipt does not pick them; the add page stays open for the next supplier, so it is closed by hand and the new one chosen from the dropdown. Unlike the cart (45), no wrong record follows, only two more taps | left as it is: the add page is the shared one under จัดการ, made to add several in a row | `receipt_lines_test.dart` |
| 47 | found writing the purchase-history e2e: a customer's ประวัติการซื้อ tab showed only the placeholder text `ประวัติการซื้อ tab` (since it was added), though pos-api has `GET /orders/customers/:customerCode` | the tab lists the customer's bills, newest first, cancelled ones marked, each opening its bill; with none it says ยังไม่มีประวัติการซื้อ, and a failed load offers a retry | `customer_orders_test.dart`; `cart_customer_test.dart` |
| 48 | found writing the sales-history e2e: a bill line's ประวัติการขาย page (`/order-history`) always listed nothing and a total of 0.00. pos-api's `GET /orders/item-details/products/:id` matched the dates as a sub-document (`form.StartDate`, not `.Time`, in `GetOrderItemOrderDetailsByProductId`), so no line ever matched; and with no range sent (the app sends none) gin's `required` did not fail on the struct-typed date, so the end stayed the zero time | fixed in pos-api (`fix/product-sales-history-dates`): the query compares times, and a missing end reads up to now. The app is unchanged. pos-api returns only standing lines here, so the page's cancelled mark is never seen from the server; it lists all of a product's lines in one answer, unpaged, as the customer's purchase history does (owner: page it?). Until that pos-api is deployed, `hosted` runs of this step fail, without stopping the chain | pos-api `order_item_details_by_product_mongo_test.go`, `get_order_item_details_by_product_id_test.go`; `selling_test.dart` "a line's sales history lists the product's two bills, and tapping the line opens the product" |
| 49 | found writing `oversell_test.dart`: a product's ขายก่อน (Sold First) row, and its ล้างค่าขายก่อน, never showed. pos-api counts each unit sold with no stock down (`soldFirst: -2` after 2, and has since before the stock ledger) and the detail showed the row only when `soldFirst > 0` | the detail shows the units sold first (`-soldFirst`) whenever it is below 0, and clears them only once the user confirms (the clear had never been reachable, and has no undo). Above 0, which a bill cancelled after its sold first was cleared leaves, nothing is shown | `product_sold_first_test.dart`; `oversell_test.dart` |

## What remains, most serious first

### Server follow-ups

Listed, not done here (the owner, 2026-11-26: "pos-api list ไว้แก้ตาม
automate test"). Each is fixed later in pos-api, test-first, and is already
watched by a test on the app side. Order of work there: 1, 2 (figures a shop
relies on) → 7, 8 → 6 → 9, 16, 26. Releases of pos-api go only to
`pos-dev-api`; never `pos-002-api` / `pos-003-api`.

**2026-11-27:** all eight are fixed in pos-api `develop` (app-devper/pos-api#52,
not yet released). The app now uses them: the customer list asks
`excludeArchived=true` and the receipt list `excludeCancelled=true`
(`pos_service_filters_test.dart`; the app-side filters stay, for a pos-api
from before the parameters, which ignores them); a bill still names an
archived customer, looked up by code (`order_detail_view_model_test.dart`);
a stock count line shows the server's `productName`, `unit` and `lotNumber`
(`stock_count_mapper_test.dart`, `stock_count_detail_line_test.dart`); the
product delete question says the stock goes to 0 in every branch
(`product_delete_question_test.dart`). The bills list keeps listing cancelled
bills on purpose (marked, not counted), so it does not ask `excludeCancelled`.

| # | What the server does | Fix in pos-api (later) | The automated test that proves it |
|---|---|---|---|
| 1 | `GetOrderRange` returns cancelled bills with no way to leave them out | a status filter (default: confirmed only) and the status in the row | pos-api handler test + `selling_test.dart` "the bills list" / "a cancelled bill is marked and not counted", with the app-side filter (`order_view_model.dart`) removed; Maestro `bill_cancel_return` (`api.js dayTotal` then equals `dayTotalAll`, and its `!=` check is turned round) |
| 2 | a bill's detail returns cancelled lines and a total of 0.00 that disagrees with its lines | return the line status and a total of the live lines | pos-api test + `selling_test.dart` "the bill detail" / "a cancelled line is marked, not counted, and offers nothing" |
| 6 | a product with stock can be deleted; its rows stay in the stock and low-stock reports | refuse (409) or zero the stock in the same transaction; reports skip deleted products | pos-api test + `product_edit_test.dart` "a product can be deleted and no longer sells" (it then needs no zeroing first) |
| 7 | `GetCustomerAll` returns ARCHIVED customers | filter by status (a param to include them) | pos-api test + Maestro `customer` (`api.js customerCount` then needs no status filter) and `customer_test.dart` "customer removal" / "a removed customer is no longer listed" |
| 8 | `GetReceives` returns CANCELLED receipts | filter by status | pos-api test + `stock_in_test.dart` "receive removal" / "a deleted draft receive is no longer listed" |
| 9 | stock count lines carry only product ids | include the product name (or the app keeps resolving it) | pos-api test + `stock_count_test.dart` "count line names" / "the stock count detail names the counted product"; Maestro `stock_count` |
| 16 | an adjustment's note is not in the history description | decide (owner): include the note | pos-api test + `stock_in_test.dart` "an adjustment up then down changes the stock by that much" (the ประวัติ rows); Maestro `stock_adjust` |
| 26 | the create-order response is what the app shows as the bill number | confirm it returns the code (the app needs it for "ขายสำเร็จ เลขที่บิล …") | pos-api test + `selling_test.dart` "a cash sale of 3 with exact payment succeeds and takes 3 from stock" (asserts `ขายสำเร็จ เลขที่บิล <code>`) |

### Open in the app

None. The last item, the range and price dropdowns (bills date range,
expired products' range, the cart line's price) whose options were not text
on the web, was fixed 2026-12-20: they use `readableOption`, pinned by
`order_page_test.dart` "each bills date range is a readable option on the
web", `products_expired_page_test.dart` "each expiry range is a readable
option on the web" and `line_discount_test.dart` "each price of a line is a
readable option on the web".

### Questions for the owner, and screens with no way in

Below ("Questions for the owner", "Screens with no way in from the UI").
The screens with no way in are walked and laid out by the widget tests
(`test/support/manage_screens.dart`), but no end-to-end test can reach them.

### Features no automated test drives yet

From the coverage table in [e2e.md](e2e.md#2-coverage): each could be driven
(none needs a camera, file dialog or passkey), and none is yet: the compliance info
dialog (patient, prescriber, pharmacist); several carts; filling and
saving the product form's drug
section (ข้อมูลยา).

## The findings in detail

### Figures and data a shop relies on

| # | What a user sees | Where | Effect | Pinned by |
|---|---|---|---|---|
| 1 | **Fixed 2026-11-26** (the app reads pos-api's `status`: a cancelled bill stays listed, marked `ยกเลิกแล้ว`, its amount struck through, and counts in no total; the server is unchanged). A cancelled bill stays in รายการขาย, unmarked, and its amount stays in the screen's Total | `presentation/order/main/order_view_model.dart:40-57` (sums every bill returned); pos-api `data/repositories/order.go:105` `GetOrderRange` (no status filter) | The day's Total on the bills screen is overstated by every cancelled bill. Observed: after the local runs the screen showed `Total ฿ 870.00`, made only of cancelled E2E bills | `selling_test.dart` "the bills list" / "a cancelled bill is marked and not counted" (row marked, ยอดรวม equals today's bills not cancelled); `order_view_model_test.dart` "a cancelled bill stays listed but counts in no total"; `order_list_tile_test.dart` |
| 2 | **Fixed 2026-11-26** (a cancelled line stays on the bill marked `ยกเลิกแล้ว`, struck through, counts in no total, and offers no delete, history or return). After a line is cancelled, the bill detail still lists it, still sums it into its Total, and still offers delete and return on it. The server's bill total is 0.00 | `presentation/order/detail/order_detail_page.dart:248` (list of every line), `:386` (`getTotalPrice` sums all); pos-api `data/repositories/order.go:444` (returns every line) | The bill detail disagrees with the list row and the server. Observed | `selling_test.dart` "the bill detail" / "a cancelled line is marked, not counted, and offers nothing"; `order_detail_view_model_test.dart` "the bill totals"; `order_line_tile_test.dart` |
| 3 | **Fixed 2026-11-26** (the edit form opens on the customer's own type). Editing a customer (even only the phone) resets its type to ลูกค้าทั่วไป | `presentation/customer/edit/customer_edit_page.dart:59` (`_customer = customerTypes.first`), `:138-143` (`_setupData` never sets the type) | The type picks the price tier (`domain/model/order/order_item.dart:63`), so a wholesale or regular customer silently loses its prices after any edit. Observed | `customer_test.dart` "editing only the phone keeps the customer type" and "editing a wholesale customer's phone (made by the API) keeps its type"; `customer_edit_page_test.dart` |
| 4 | **Fixed 2026-11-26** (the grid reloads after each sale; the test below runs). After a sale, the selling grid still shows the stock from before the sale until the screen is left | `presentation/home/main/product_search.dart:41-44` (loads in `initState` only); `presentation/home/main/cart_page.dart:75-81` (the sale reloads nothing) | A cashier reads wrong on-hand figures, e.g. `คงเหลือ 10 ชิ้น` after selling 3. Observed | `selling_test.dart` "after a sale the grid shows the new stock" |
| 5 | **Fixed 2026-11-26** (`checkLogin` builds on the state after its `await`). No one, an admin included, ever gets the bills date-range dropdown, so no earlier day's bills can be viewed in the app | `presentation/order/main/order_view_model.dart:60-63` (`checkLogin` reads `_state.value` before its `await` and writes that stale copy back, wiping the `ranges` set by `initData` meanwhile) | The bills screen shows today only: a shop cannot look up yesterday's sales or a past bill in the app. Observed | `navigation_test.dart` "an admin can choose the date range of the bills" (runs; user and manager assert no dropdown); `order_view_model_test.dart` "the role answer keeps the ranges set while it was awaited" |
| 6 | **App side fixed 2026-11-26** (deleting a product with stock asks `สินค้านี้มีสต็อกคงเหลือ <n> <unit> ต้องการลบใช่หรือไม่?` first; the server follow-up stands). A product with stock on hand can be deleted, and its stock stays in pos-api's stock report | the app's delete (`presentation/product/edit/product_edit_page.dart` `_showConfirmDialog`) asks nothing about stock; pos-api `data/repositories/product_stock.go:635-672` (`buildStockReportPipeline`) and `:567-610` (`buildLowStockProductsPipeline`) sum `product_stocks` and join `products` with no `deletedDate` filter | The stock report keeps the quantity and cost of deleted products for good; a deleted product at 0 shows in the low-stock list. Read in code (pos-api), and observed: the suite deletes products with stock | `product_edit_test.dart` "a product can be deleted and no longer sells" (the question, answered no, before the lot is zeroed); `product_delete_question_test.dart`. The pos-api report filter is a server follow-up; the suite still zeroes the lots and deletes the stock rows before every product delete |
| 7 | **Fixed 2026-11-26** (the app leaves ARCHIVED customers out of the list and of the selling screen's customer picker; the server is unchanged, and an old bill still finds its customer). A removed customer stays in the customer list | pos-api `data/repositories/customer.go:109-124` (sets ARCHIVED), `:40` (`GetCustomerAll` returns every status); `presentation/customer/main/customers_view_model.dart:24-28`, `data/repositories/customer_repository_impl.dart:30-31` (no filter) | Removed customers look current; the list grows forever. Observed | `customer_test.dart` "a removed customer is no longer listed" and the removal in "a customer can be added, seen, changed and removed"; `customers_view_model_test.dart`, `customer_search_view_model_test.dart`; Maestro `customer` |
| 8 | **Fixed 2026-11-26** (the app leaves CANCELLED receipts out of the list and its search; the server is unchanged). A deleted draft receipt stays in the receipt list, unmarked | pos-api `data/repositories/receive.go:522-535` (`CancelReceiveById` sets CANCELLED), `:117` (`GetReceives` returns every status); `presentation/receive/main/receives_view_model.dart:48-50` (no filter) | The list reads as if the delete had not worked. Observed | `stock_in_test.dart` "a deleted draft receive is no longer listed" and "a draft receive can be deleted"; `receives_view_model_test.dart` |
| 9 | **Fixed 2026-11-26** (the detail looks the names up in the product catalogue; an unknown product still falls back to its id). The stock count detail titles each line `สินค้า <product id>` | `presentation/stock_count/manage/stock_count_manage_page.dart:124`; the count lines carry only ids | A user cannot tell which product a counted line is. Observed | `stock_count_test.dart` "the stock count detail names the counted product" and the chain's detail check; `stock_count_manage_view_model_test.dart`, `stock_count_detail_line_test.dart` |
| 10 | **Fixed 2026-11-26** (the alert now reads `ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง [UM-401-004]`; `auth_test.dart` asserts it). A wrong password is reported as `เซสชันหมดอายุ กรุณาเข้าสู่ระบบใหม่ [UM-401-004]` ("session expired") | `libraries/common/lib/core/network/error_mapper.dart:27` (every 401 becomes `AuthException`), `libraries/common/lib/core/error/failure.dart:26` | Misleading message at sign-in. Observed (the alert text) | No skip. `auth_test.dart` asserts the alert carries `[UM-401-004]` |

### Usability

| # | What a user sees | Where | Effect | Pinned by |
|---|---|---|---|---|
| 11 | **Fixed 2026-11-26** (a success bar closes after 4 s; the test below runs). Success snackbars (`Add success`, `นำเข้าสต็อกสำเร็จ`, `Order success`) never close on their own | `libraries/design_system/lib/widgets/snack_bar.dart:48` (`action` defaults to true), `:61-67`; Flutter 3.38 keeps a snackbar with an action until dismissed | The snackbar covers buttons at the bottom of later screens: the receipt page's `นำเข้าสต็อก`, the stock count's `เพิ่มสินค้า`. Observed | `stock_in_test.dart` "the receipt page success snackbar closes on its own" |
| 12 | **Fixed 2026-11-26** (Clear uses the messenger captured when shown; `stock_count_test.dart` "success bar from an earlier screen closes, and can be cleared while it shows"). Once the screen that showed one of those snackbars is gone, its `Clear` does nothing (debug builds throw "Looking up a deactivated widget's ancestor is unsafe") | `libraries/design_system/lib/widgets/snack_bar.dart:65` (uses the showing screen's `context`) | Combined with #11, the user must swipe it away. Observed | `stock_count_test.dart` "a success snackbar from an earlier screen can be cleared" |
| 13 | **Fixed 2026-11-26** (the page reloads the list after an add, a rename and a removal). On a wide screen the customer list does not show an added customer, a removal or a rename until the user leaves and returns | `presentation/customer/main/customers_widget.dart:38-42` (loads in `initState` only), `presentation/customer/main/customer_page.dart:74-85` | A new customer looks as if it was not saved. Observed | `customer_test.dart` "a new customer appears in the list without leaving the page"; `customer_page_test.dart` |
| 14 | **Fixed 2026-11-26** (with no profile the form is empty and says `ยังไม่มีข้อมูลร้านค้า กรอกแล้วกดบันทึก`). ร้านค้าของฉัน with no shop profile yet shows a red `Error: ไม่พบข้อมูลที่ต้องการ [SY-404-002]` over the empty form | `presentation/supplier/info/supplier_info_view_model.dart:37-43` (no not-found branch); the bill detail sends the user here on exactly that error, `presentation/order/detail/order_detail_view_model.dart:113` | The screen meant to create the profile greets the user with an error. Observed. Cosmetic | `navigation_test.dart` (the tolerance is gone: the stop must show no error, and the hint when there is no profile); `supplier_info_view_model_test.dart` (the hint also goes once a profile is saved or found) |
| 15 | **Fixed 2026-11-26** (the stock tab has a ล็อต column). The product's stock tab never shows a lot's number | `presentation/product/main/product_detail_widget.dart:593` (`_buildStocks`: dates, cost, price, quantities, no lot) | A user who received lot L… cannot find it except by opening each row's adjustment dialog. Observed | `stock_in_test.dart` "the stock tab shows the received lot number"; `product_stock_card_test.dart` |
| 16 | An adjustment's note shows on the ปรับสต็อก tab but not on ประวัติ | pos-api `domain/request/product_history.go:141-151` (description from the reason only); `presentation/product/stock/stock_adjustment_history_widget.dart:123-126` shows the note | Observed. Probably by design: the note is visible where adjustments are listed. Not pinned | — |

### Layout (fixed sizes too small for the app's Sarabun text)

All fixed 2026-11-26. Every layout test now pumps with the app's own
fonts (`test/support/app_fonts.dart`) at 360×640 and 1400×900, and
`test/presentation/layout_sweep_test.dart` lays out each main screen and
dialog the widget tests can build at both sizes, and each dialog also at
640×360 (a phone held sideways: the number and return dialogs scroll), and
fails on any overflow.
Since Task 6 it also lays out the bills list, the supplier, category and
stock count pages, a product's sales history, the lot form and each tab of
the product detail but ประวัติ (`test/support/manage_screens.dart`). It does
not reach the bill detail page as a whole, the receipt page as a whole, the
shop profile, the product detail's ประวัติ tab, sign-in and splash (UM), and
the home shell with real navigation: no widget test has their fakes yet.

| # | What a user sees | Where | Effect | Pinned by |
|---|---|---|---|---|
| 17 | **Fixed 2026-11-26** (the picker's row has no fixed height). The receipt page's supplier picker overflows its box; the chosen name is clipped | `presentation/receive/manage/receive_manage_page.dart:224-225` (a labelled dropdown in a 50 px `SizedBox`) | Clipped text, about 30 px of overflow. Observed | `stock_in_test.dart` "the receipt page shows the chosen supplier without overflow" (runs; the tolerance is gone); `receive_supplier_picker_test.dart` |
| 18 | **Fixed 2026-11-26** (`DecimalInput`'s display sizes itself and the dialog grows to its content, up to 600 px). The quantity dialog `จำนวนสินค้า` overflows | `libraries/design_system/lib/widgets/dialogs.dart:99-100` (430 px), `libraries/design_system/lib/widgets/decimal_input.dart:94` (100 px box), `:103` (the Column that overflows) | 12–13 px overflow. Observed | `selling_test.dart` "the quantity and payment dialogs fit their text" (runs; the tolerance is gone); `quantity_dialog_layout_test.dart` |
| 19 | **Fixed 2026-11-26** (the dialog is as tall as its content, up to 720 px, and scrolls on a phone lower than that; the summary amounts shrink to one line on a narrow phone instead of wrapping). The payment dialog's `ยอดรับเงินรวม` display overflows | `presentation/home/main/payment_screen.dart:214` (100 px box), `:221` (the Column that overflows) | 18 px overflow (42 and 27 px on a 360×640 phone). Observed | Same E2E test as #18; `payment_dialog_layout_test.dart`; `cart_page_sale_test.dart` (its filter for this overflow is gone) |
| 28 | **Fixed 2026-11-26**, found by the layout sweep: the stock tab's ปรับจำนวนคงเหลือ dialog overflows, like #18 | `presentation/product/stock/product_stock_quantity_widget.dart` (`showStockQuantityDialog`, a fixed 320×430 dialog around `DecimalInput`) | 13 px overflow. Observed in a widget test | `layout_sweep_test.dart` "the stock quantity dialog lays out without overflow" |
| 29 | **Fixed 2026-11-26** (`98d1d1b`, `4fa1a2a`): under 440 px of cart a line puts its four quantity buttons on a row of their own under the name, unit and price; from 440 px it is one row as before. Found by the accessibility walk: on a 360 px phone the cart is 309 px (the screen less its 51 px cart slots) and the line's buttons and price took 288 px and its padding 40 (`Trailing widget consumes the entire tile width`). The fault was wider than that phone: the tablet's 340 px cart left the name about 12-20 px, the desktop's 400 px cart 16 px (measured), the emulator's 411 px phone (a 360 px cart) about 32-40 px | `presentation/home/main/cart_widget.dart` `CartOrderItem` | Observed in widget tests | `cart_order_item_layout_test.dart` (309, 340, 400 px: the whole name laid out, nothing overflows, every button named and tapped; 480 px: one row) |
| — | **Checked 2026-11-26, no fault**: the product's stock row (eight columns since #15) overflowed by 264 px on a 360 px phone with a long lot number; it now scrolls sideways. The cart line's price column, the cancelled-bill marks and the bill code fit at 360 px in the app's fonts | `presentation/product/main/product_stock_card.dart` | — | `product_stock_card_test.dart`; `cart_order_item_layout_test.dart`; `cancelled_marks_layout_test.dart` |

### Security and hygiene

| # | What happens | Where | Effect | Pinned by |
|---|---|---|---|---|
| 20 | In any debug build, the HTTP logger prints every request header (`Authorization` included) and full request and response bodies: sign-in passwords, access tokens | `libraries/common/lib/core/network/http_logging_interceptor.dart:15-38`; added for every app in `features/um/lib/container.dart:52`; printed by `setupLogging` (`:34-41`), which `main.dart:16` of both POS and SM calls | Credentials in console logs, e.g. a debug build run against production. Read in code. The suite leaves `setupLogging` out so that nothing is printed | — (cannot be asserted without printing secrets) |
| 21 | The app builds its first screen twice at start: two splash pages, then two sign-in pages, are in the tree | `presentation/app.dart:62` (`initialRoute: '/um-splash'` also pushes `/`), `presentation/router.dart:130-132` (`/` builds the splash again); each splash runs keep-alive, `features/um/lib/presentation/splash/splash_page.dart:51` | Duplicate work at start, and two keep-alive calls are possible. Observed (two sign-in pages; the suite uses `.hitTestable()` to pick the top one). The double keep-alive is read in code | — |

## Found by the Maestro flows

The flows in [e2e-maestro.md](e2e-maestro.md) read the app through its
accessibility tree, on a phone layout and on the web. What that showed:

| # | Finding | Where | Seen on |
|---|---|---|---|
| 22 | **Fixed 2026-11-26**, as #10. A wrong password is answered with "เซสชันหมดอายุ กรุณาเข้าสู่ระบบใหม่ [UM-401-004]" — the text of an expired session, not of a wrong password | the sign-in alert | Android, web |
| 23 | **Fixed 2026-11-26** (every icon-only control has a name in the app's strings, Thai and English, and no two on a screen the walk visits share one; a row's buttons name the row's product, lot or customer: a cart line its product and unit, a bill line its quantity, product, unit and amount, a lot with no number its row. Two bill lines alike in all four would still share names). Controls with no accessible name: the back arrows of the list headers, the products list's clear, sort and menu buttons, the add-supplier button on a receipt, the bill detail's four actions, the cart line's add and remove, the stock row's lot actions (shared names), the keypad's backspace | `cart_widget.dart`, `customer_list_header.dart`, `products_widget.dart`, `receives_widget.dart`, `receive_manage_page.dart`, `receive_supplier_picker.dart`, `order_detail_header.dart`, `order_line_tile.dart`, `product_stock_card.dart`, design_system `input_number.dart`, `buttons.dart` | Android (TalkBack would say only "button"). Pinned by `test/presentation/accessibility_walk_test.dart` (16 screens and widgets, phone and desktop: every tappable has a name, none shared) |
| 24 | **Fixed 2026-11-26** (a row's texts are one node of their own beside its buttons, `ReadableTile`; titles are header nodes; a dropdown option's name is a node of its own inside its menu item). On the web, text inside a list row that also holds a button does not reach assistive technology: the product name on a cart line, the chosen customer, the lines of a bill and of a receipt; nor do dialog, list and cart titles, nor the options of an open dropdown. Cause: Flutter web writes a node's label as text only when it has no children, and a menu item's only as an `aria-label` | Flutter web semantics of `ListTile` with a leading or trailing control, `TitleBar`, `DropdownButton` | web. Pinned by `text_beside_controls_semantics_test.dart`, `customer_list_header_test.dart`, design_system `title_semantics_test.dart`, `dropdown_input_semantics_test.dart`; Maestro `sell_and_bill`, `customer`, `receive_stock` read them by their own text |
| 25 | **Fixed 2026-11-26** (the customer list has a search, `ค้นหาลูกค้า...`, by name, code and phone; a receipt line picks its product through the app's product picker and its search; the flows use both). Choosing needs scrolling through everything: the customer list has no search, and a receipt line picks its product from a plain dropdown of every product | `customers_widget.dart`, `receive_item_dialog.dart:48` | both |
| 26 | **Fixed 2026-11-26**: the sale says `ขายสำเร็จ เลขที่บิล <code>`, a bill row shows its number above its time, the labels read ยอดรวม, ต้นทุน, กำไร. After a sale the app shows no bill number (only "Order success"); the bills list numbers rows by position, so a bill can only be recognised by its time and total. Labels there are English (Total, Cost, Profit) among Thai | `order_page.dart`, `order_detail_page.dart` | both |
| 27 | **Fixed 2026-11-26** (`AppShell` keeps its body in a `SafeArea`; `design_system/test/app_shell_safe_area_test.dart`). On the phone layout the menu button of the products screen sits partly under the status bar | products screen, narrow layout | Android |

Findings 7 (a removed customer stays listed, fixed 2026-11-26: the customer
flow now waits for the row to leave the list), 19 (payment dialog overflow) and
the never-closing success bar that covers the import button on a narrow screen
(#11, fixed 2026-11-26) were met again by the flows.

The paused Edge run also found that on the web, after paying, the focus stayed
on the page instead of the search field, so the next scan went nowhere. Fixed
2026-11-26: the field takes the focus after each sale on every platform
(`cart_page_sale_test.dart`; `sell_and_bill` checks it on the web).

Seen and left as it is: the lot form keeps 20 characters of a lot number
(a GS1 lot's longest) and drops the rest as it is typed, while a receipt line
and the lot edit page take any length. `stock_lots_test.dart` uses a 19-character lot.

## Questions for the owner

These may be intended. Each needs a decision rather than a fix.

1. **A manager sees exactly what a user sees.** Every gate in the app is
   `atLeast(Role.admin)` (`presentation/home/main/home_view_model.dart:40`,
   `presentation/order/main/order_view_model.dart:62`,
   `presentation/order/detail/order_detail_view_model.dart:59`; roles are
   ordered user < manager < admin in
   `features/um/lib/domain/entities/auth/role.dart:6-10`). Observed in
   `navigation_test.dart` "a manager sees what a user sees". Is MANAGER meant
   to have more?
2. **Removed records stay listed.** pos-api soft-deletes: customers are
   archived, draft receipts and bills are cancelled, and it returns those
   records from its list endpoints. The app now decides (2026-11-26):
   archived customers and cancelled receipts are left out of their lists
   (#7, #8), cancelled bills are shown marked (#1). Filtering in the API
   instead is still open.
3. **Reports and the bills screen disagree.** pos-api's order analytics
   count only ACTIVE and CONFIRMED bills
   (`data/repositories/order_analytics.go:174`, `:192`), while the app's
   bills screen included cancelled ones (#1, fixed 2026-11-26: the screen's
   ยอดรวม now leaves them out, as the reports do).
4. **Decided 2026-12-19 (#158): `Store` is every shop bill.** The `Store`
   chip (หน้าร้าน) kept only `Cash` (or untyped) bills, so a PromptPay sale
   made at the till showed only under `All`. It now keeps every bill that is
   not `Online`; `selling_test.dart` "a PromptPay sale …" asserts both bills
   under หน้าร้าน and neither under ออนไลน์.
5. **A product's หมด / ใกล้หมด and the stock sort add up every unit.**
   pos-api keeps each unit's stock apart and converts none
   (`docs/business-logic/02-product-and-inventory.md`, Multi-Unit Logic), but
   the product list's cue, its stock filter and sort, and the selling grid's
   figures sum the quantities of all units: 0 pieces and 5 boxes is "in
   stock", and 3 pieces and 2 boxes count as 5. Which unit should
   `minStock` and the cues read?
6. **pos-api lets two units share a barcode.** The business rules call a
   duplicate barcode an error, but `product_units` has no unique index and
   the create checks nothing; a scan then finds whichever comes first.
7. **pos-api's rule errors reach the cashier in English.** Every rule it
   refuses with (`ErrUnitSizeFixed`, `ErrUnitInUse`, `ErrReceiveLocked`, …;
   17 in `app/data/repositories`) is an English sentence, and the app shows
   it as it comes with the generic `PD-400-002`. Translating them needs a code
   per rule from pos-api and the app's Thai text for each.

## Screens with no way in from the UI

**2026-12-20:** the categories (ประเภทสินค้า), suppliers (ร้านขายสินค้า)
and expiring stock (สินค้าหมดอายุ) lists now have a card each on จัดการ
(`home_database_page.dart`; `navigation_back_test.dart` "จัดการ opens …"), so
they, and the add, edit and lot pages reached from them, have a way in.

These routes exist in `presentation/router.dart`, but no screen navigates to
them. Each was checked by searching `presentation/` for the route constant
outside `constants.dart` and `router.dart`. A user can never open them, so
they are untested.

| Route (`presentation/constants.dart`; by name, line numbers drift) | Page | Note |
|---|---|---|
| `productAddRoute` `/product-add` | none | not in the router ("Page Not Found"). The add form is embedded in the products screen |
| `customerAddRoute`, `customerEditRoute` | none | not in the router (`customersRoute` is, opened by จัดการ's จัดการลูกค้า card). The add and edit forms are embedded in the customer list |
| `scanRoute` `/scan` on the web | `presentation/router.dart` (`case scanRoute`) | the web build shows only `Scanner is not available on web`. The button that opens it is hidden on the web (`presentation/home/main/product_search.dart`, `kIsWeb`) |

## What the suite itself cannot see

- How a browser renders the app (the suite runs on the Dart VM).
- Web-only code behind `kIsWeb` and conditional imports: PDF and CSV
  downloads, the web scanner placeholder, the browser passkey.
- The camera scanner.
- The file picker (CSV product import).
- Passkey sign-in.
- The date pickers.
- The SM app.
- UM's user management screens (the tile is only checked to be shown).

The hosted target (`api.devper.app`) has not been run by the suite's
authors. Everything above was observed on the local stack, built from the
pos-api and um-api checkouts named at the top.
