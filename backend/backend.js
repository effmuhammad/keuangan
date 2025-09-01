/**
 * Google Apps Script CRUD API for "Catatan Pengeluaran" Sheet
 * 
 * This script creates a REST API for managing expense data with the following endpoints:
 * - GET /api/expenses - Get all expenses
 * - GET /api/expenses/:id - Get expense by id (row number)
 * - GET /api/expenses/byMonth/:monthYear - Get expenses filtered by month and year with pagination
 * - POST /api/expenses - Create new expense
 * - PUT /api/expenses/:id - Update expense by id
 * - DELETE /api/expenses/:id - Delete expense by id
 */

// Configuration
const SHEET_NAME = "Catatan Pengeluaran";
const HEADER_ROW = 1;

// Column indexes (1-based)
const COL_BULAN_TAHUN = 1;
const COL_TANGGAL = 2;
const COL_KETERANGAN = 3;
const COL_JENIS = 4;
const COL_JUMLAH = 5;

/**
 * Configuration for performance optimization
 */
const USE_CACHING = true;
const CACHE_EXPIRATION_SECONDS = 300; // 5 minutes
const PAGE_SIZE = 20; // Number of records per page for pagination

/**
 * Setup web app
 */
function doGet(e) {
  const action = e.parameter.action;
  const id = e.parameter.id;
  const page = parseInt(e.parameter.page) || 1;
  const pageSize = parseInt(e.parameter.pageSize) || PAGE_SIZE;
  const sortBy = e.parameter.sortBy || "tanggal";
  const sortDir = e.parameter.sortDir || "desc";
  const query = e.parameter.query;
  const monthYear = e.parameter.monthYear;
  const data = e.parameter.data;

  try {
    if (action === "list") {
      return handleResponse(getAllExpenses(page, pageSize, sortBy, sortDir));
    } else if (action === "get" && id) {
      return handleResponse(getExpenseById(id));
    } else if (action === "getByMonth" && monthYear) {
      return handleResponse(getExpensesByMonth(monthYear, page, pageSize, sortBy, sortDir));
    } else if (action === "search" && query) {
      return handleResponse(searchExpenses(query));
    } else if (action === "count") {
      return handleResponse(getExpenseCount());
    }
    // CORS Workaround: Handle write operations via GET
    else if (action === "create" && data) {
      // Parse the encoded data parameter
      const payload = JSON.parse(decodeURIComponent(data));
      return handleResponse(createExpense(payload));
    } else if (action === "update" && id && data) {
      // Parse the encoded data parameter
      const payload = JSON.parse(decodeURIComponent(data));
      return handleResponse(updateExpense(id, payload));
    } else if (action === "delete" && id) {
      return handleResponse(deleteExpense(id));
    } else {
      throw new Error("Invalid action or missing parameters");
    }
  } catch (error) {
    return handleResponse(handleError(error), 500);
  }
}

/**
 * Handle POST, PUT, DELETE requests
 */
function doPost(e) {
  const action = e.parameter.action;
  const id = e.parameter.id;
  let payload;

  try {
    // Parse the JSON data from the request
    if (e.postData && e.postData.contents) {
      payload = JSON.parse(e.postData.contents);
    }

    if (action === "create" && payload) {
      return handleResponse(createExpense(payload));
    } else if (action === "update" && id && payload) {
      return handleResponse(updateExpense(id, payload));
    } else if (action === "delete" && id) {
      return handleResponse(deleteExpense(id));
    } else {
      return handleResponse({ status: "error", message: "Invalid action" }, 400);
    }
  } catch (error) {
    return handleResponse(handleError(error), 500);
  }
}

/**
 * Return a formatted response
 */
function handleResponse(data, statusCode = 200) {
  const response = ContentService.createTextOutput(JSON.stringify(data))
    .setMimeType(ContentService.MimeType.JSON);

  return response;
}

/**
 * Get all expenses from the sheet
 */
function getAllExpenses(page = 1, pageSize = PAGE_SIZE, sortBy = "tanggal", sortDir = "desc") {
  // Try to get from cache first
  const cacheKey = `all_expenses_${page}_${pageSize}_${sortBy}_${sortDir}`;
  const cachedData = getCachedData(cacheKey);

  if (cachedData) {
    return cachedData;
  }

  const sheet = getExpenseSheet();

  // Get total count for pagination
  let totalCount = getExpenseCount().data.count;

  // Calculate pagination values
  const startRow = (page - 1) * pageSize + HEADER_ROW + 1; // +1 for header row
  const endRow = Math.min(startRow + pageSize - 1, sheet.getLastRow());

  // Get only the range we need instead of all data
  let dataRange;
  let expenses = [];

  if (startRow <= endRow) {
    // Load only the visible range for better performance
    dataRange = sheet.getRange(startRow, 1, endRow - startRow + 1, 5).getValues();

    // Process the data
    for (let i = 0; i < dataRange.length; i++) {
      const row = dataRange[i];
      if (row[0]) { // Check if the row has data
        expenses.push({
          id: startRow + i, // Row number as ID
          bulanTahun: row[COL_BULAN_TAHUN - 1],
          tanggal: formatDate(row[COL_TANGGAL - 1]),
          keterangan: row[COL_KETERANGAN - 1],
          jenis: row[COL_JENIS - 1],
          jumlah: row[COL_JUMLAH - 1]
        });
      }
    }

    // Apply sorting
    if (sortBy) {
      expenses.sort((a, b) => {
        let aVal = a[sortBy];
        let bVal = b[sortBy];

        // Special handling for dates
        if (sortBy === "tanggal") {
          aVal = new Date(aVal.split("/").reverse().join("-"));
          bVal = new Date(bVal.split("/").reverse().join("-"));
        }

        if (sortDir.toLowerCase() === "asc") {
          return aVal > bVal ? 1 : -1;
        } else {
          return aVal < bVal ? 1 : -1;
        }
      });
    }
  }

  // Calculate pagination metadata
  const totalPages = Math.ceil(totalCount / pageSize);

  const result = {
    status: "success",
    data: expenses,
    pagination: {
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
      totalCount: totalCount,
      hasNextPage: page < totalPages,
      hasPrevPage: page > 1
    }
  };

  // Cache the result
  setCachedData(cacheKey, result);

  return result;
}

/**
 * Check if a row exists in the index
 */
function rowExistsInIndex(rowId) {
  if (!USE_CACHING) return null;

  try {
    const cache = CacheService.getScriptCache();
    return cache.get(`row_exists_${rowId}`) === "1";
  } catch (e) {
    return null;
  }
}

/**
 * Get an expense by ID (row number) with optimized validation
 */
function getExpenseById(id) {
  // Try to get from cache first
  const cacheKey = `expense_${id}`;
  const cachedData = getCachedData(cacheKey);

  if (cachedData) {
    return cachedData;
  }

  const rowNum = parseInt(id);

  if (isNaN(rowNum) || rowNum <= HEADER_ROW) {
    throw new Error("Invalid ID");
  }

  try {
    const sheet = getExpenseSheet();

    // Periksa apakah ID berada dalam rentang valid sheet
    if (rowNum > sheet.getLastRow()) {
      throw new Error("Expense not found - ID beyond data range");
    }

    // Only read the specific row we need, not the entire sheet
    const row = sheet.getRange(rowNum, 1, 1, 5).getValues()[0];

    // Check if row exists and has data
    if (!row[0] || row[0] === "") {
      throw new Error("Expense not found - Empty row");
    }

    const result = {
      status: "success",
      data: {
        id: rowNum,
        bulanTahun: row[COL_BULAN_TAHUN - 1],
        tanggal: formatDate(row[COL_TANGGAL - 1]),
        keterangan: row[COL_KETERANGAN - 1],
        jenis: row[COL_JENIS - 1],
        jumlah: row[COL_JUMLAH - 1]
      }
    };

    // Cache the result
    setCachedData(cacheKey, result);

    return result;
  } catch (e) {
    console.error(`Error fetching expense ID ${id}: ${e.message}`);
    throw new Error("Expense not found");
  }
}

/**
 * Create a new expense
 */
function createExpense(data) {
  validateExpenseData(data);

  const sheet = getExpenseSheet();
  const lastRow = sheet.getLastRow();

  // Format date if it's a string
  let tanggal = data.tanggal;
  if (typeof tanggal === 'string') {
    tanggal = parseDate(tanggal);
  }

  // Format amount to number if it's a string
  let jumlah = data.jumlah;
  if (typeof jumlah === 'string') {
    jumlah = parseFloat(jumlah.replace(/,/g, ''));
  }

  // Add new row
  sheet.appendRow([
    data.bulanTahun,
    tanggal,
    data.keterangan,
    data.jenis,
    jumlah
  ]);

  // Clear cache after update - need to be more thorough
  clearCache();

  // Force rebuild of index
  createIndexes();

  return {
    status: "success",
    message: "Expense created successfully",
    data: {
      id: lastRow + 1,
      bulanTahun: data.bulanTahun,
      tanggal: formatDate(tanggal),
      keterangan: data.keterangan,
      jenis: data.jenis,
      jumlah: jumlah
    }
  };
}

/**
 * Update an existing expense
 */
function updateExpense(id, data) {
  validateExpenseData(data);

  const sheet = getExpenseSheet();
  const rowNum = parseInt(id);

  if (isNaN(rowNum) || rowNum <= HEADER_ROW) {
    throw new Error("Invalid ID");
  }

  // Format date if it's a string
  let tanggal = data.tanggal;
  if (typeof tanggal === 'string') {
    tanggal = parseDate(tanggal);
  }

  // Format amount to number if it's a string
  let jumlah = data.jumlah;
  if (typeof jumlah === 'string') {
    jumlah = parseFloat(jumlah.replace(/,/g, ''));
  }

  // Update row
  sheet.getRange(rowNum, COL_BULAN_TAHUN, 1, 5).setValues([
    [data.bulanTahun, tanggal, data.keterangan, data.jenis, jumlah]
  ]);

  // Clear cache after update - need to be more thorough
  // First clear the specific expense entry
  clearCache(`expense_${id}`);

  // Then clear all collection caches
  clearCache();

  // Force rebuild of index
  createIndexes();

  return {
    status: "success",
    message: "Expense updated successfully",
    data: {
      id: rowNum,
      bulanTahun: data.bulanTahun,
      tanggal: formatDate(tanggal),
      keterangan: data.keterangan,
      jenis: data.jenis,
      jumlah: jumlah
    }
  };
}

/**
 * Delete an expense
 */
function deleteExpense(id) {
  const sheet = getExpenseSheet();
  const rowNum = parseInt(id);

  if (isNaN(rowNum) || rowNum <= HEADER_ROW) {
    throw new Error("Invalid ID");
  }

  sheet.deleteRow(rowNum);

  // Clear cache after deletion - need to be more thorough
  // First clear the specific expense entry
  clearCache(`expense_${id}`);

  // Then clear all collection caches
  clearCache();

  // Force rebuild of index
  createIndexes();

  return {
    status: "success",
    message: "Expense deleted successfully"
  };
}

/**
 * Validate expense data
 */
function validateExpenseData(data) {
  if (!data.bulanTahun) throw new Error("Bulan Tahun is required");
  if (!data.tanggal) throw new Error("Tanggal is required");
  if (!data.keterangan) throw new Error("Keterangan is required");
  if (!data.jenis) throw new Error("Jenis is required");
  if (!data.jumlah) throw new Error("Jumlah is required");

  return true;
}

/**
 * Helper function to get the expense sheet
 */
function getExpenseSheet() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  let sheet = ss.getSheetByName(SHEET_NAME);

  // Create sheet if it doesn't exist
  if (!sheet) {
    sheet = ss.insertSheet(SHEET_NAME);
    sheet.appendRow(["Bulan Tahun", "TANGGAL", "KETERANGAN", "JENIS", "JUMLAH"]);

    // Format header
    sheet.getRange(1, 1, 1, 5).setFontWeight("bold");

    // Limit sheet to only use columns A-E (remove extra columns)
    try {
      if (sheet.getMaxColumns() > 5) {
        sheet.deleteColumns(6, sheet.getMaxColumns() - 5);
      }
    } catch (e) {
      console.error("Tidak dapat menghapus kolom tambahan: " + e.message);
      // Jika gagal menghapus, kita akan sembunyikan kolom
      if (sheet.getMaxColumns() > 5) {
        for (let i = 6; i <= sheet.getMaxColumns(); i++) {
          sheet.hideColumn(sheet.getRange(1, i, 1, 1));
        }
      }
    }

    // Add example data when creating a new sheet
    addExampleData(sheet);

    // Setup formatting for new sheet
    setupSheetFormatting(sheet);
  } else {
    // Setup additional formatting and restrictions
    setupSheetFormatting(sheet);
  }

  return sheet;
}

/**
 * Get sheet but with caching to reduce overhead
 */
function getCachedSheet() {
  const cacheKey = "sheet_details";
  const cachedData = getCachedData(cacheKey);

  if (cachedData) {
    return cachedData;
  }

  // Get basic sheet details without loading all data
  const sheet = getExpenseSheet();
  const lastRow = sheet.getLastRow();
  const details = {
    lastRow: lastRow,
    headerRow: HEADER_ROW,
    name: SHEET_NAME
  };

  // Cache sheet details for 5 minutes
  setCachedData(cacheKey, details);

  return details;
}

/**
 * Setup additional sheet formatting and restrictions
 */
function setupSheetFormatting(sheet) {
  try {
    // Limit the sheet to only have 5 columns (A-E)
    const currentColumns = sheet.getMaxColumns();
    if (currentColumns > 5) {
      try {
        sheet.deleteColumns(6, currentColumns - 5);
      } catch (e) {
        // Jika tidak bisa menghapus kolom, coba alternatif lain
        console.log("Tidak dapat menghapus kolom: " + e.message);
        // Sembunyikan kolom yang tidak digunakan
        if (currentColumns > 5) {
          for (let i = 6; i <= currentColumns; i++) {
            sheet.hideColumn(sheet.getRange(1, i, 1, 1));
          }
        }
      }
    }

    // Format the header row
    sheet.getRange(1, 1, 1, 5).setFontWeight("bold").setBackground("#f3f3f3");

    // Set column widths for better readability
    sheet.setColumnWidth(1, 120); // Bulan Tahun
    sheet.setColumnWidth(2, 100); // TANGGAL
    sheet.setColumnWidth(3, 250); // KETERANGAN
    sheet.setColumnWidth(4, 150); // JENIS
    sheet.setColumnWidth(5, 120); // JUMLAH

    // Format JUMLAH column as currency
    if (sheet.getLastRow() > 1) {
      const dataRange = sheet.getRange(2, 5, Math.max(1, sheet.getLastRow() - 1), 1);
      dataRange.setNumberFormat("#,##0");

      // Format date column
      const dateRange = sheet.getRange(2, 2, Math.max(1, sheet.getLastRow() - 1), 1);
      dateRange.setNumberFormat("dd/mm/yyyy");
    }
  } catch (e) {
    console.error("Error saat memformat sheet: " + e.message);
  }
}

/**
 * Cache utility functions
 */
function getCachedData(key) {
  if (!USE_CACHING) return null;

  try {
    const cache = CacheService.getScriptCache();
    const cached = cache.get(key);

    if (cached) {
      return JSON.parse(cached);
    }
  } catch (e) {
    console.error("Cache error:", e);
  }

  return null;
}

function setCachedData(key, data, expirationInSeconds = CACHE_EXPIRATION_SECONDS) {
  if (!USE_CACHING) return;

  try {
    const cache = CacheService.getScriptCache();
    cache.put(key, JSON.stringify(data), expirationInSeconds);
  } catch (e) {
    console.error("Cache error:", e);
  }
}

function clearCache(key) {
  if (!USE_CACHING) return;

  try {
    const cache = CacheService.getScriptCache();
    if (key) {
      cache.remove(key);
    } else {
      // Clear all expense-related cache
      // Find and remove all cached keys that match our patterns
      const allPrefixes = [
        "all_expenses_",
        "expense_",
        "expenses_",
        "sheet_details",
        "expense_count"
      ];

      // Get all keys from cache - unfortunately, we can't enumerate them directly
      // So we'll create a more comprehensive list of likely keys to clear
      const keysToRemove = [];

      // Add generic cache keys
      keysToRemove.push("all_expenses", "expense_count", "sheet_details");

      // Add pagination-related keys (for all possible combinations we might have cached)
      for (let page = 1; page <= 10; page++) {
        keysToRemove.push(`all_expenses_${page}_${PAGE_SIZE}_tanggal_desc`);
        keysToRemove.push(`all_expenses_${page}_${PAGE_SIZE}_tanggal_asc`);
        keysToRemove.push(`all_expenses_${page}_${PAGE_SIZE}_jumlah_desc`);
        keysToRemove.push(`all_expenses_${page}_${PAGE_SIZE}_jumlah_asc`);
      }

      // Add month-specific cache keys for recent months
      const months = ["Januari", "Februari", "Maret", "April", "Mei", "Juni",
        "Juli", "Agustus", "September", "Oktober", "November", "Desember"];
      const currentDate = new Date();
      const currentYear = currentDate.getFullYear();
      const currentMonth = currentDate.getMonth();

      // Add keys for the last 3 months and next month
      for (let i = -3; i <= 1; i++) {
        let targetMonth = (currentMonth + i + 12) % 12; // Handle wraparound
        let targetYear = currentYear;
        if (currentMonth + i < 0) targetYear--;
        if (currentMonth + i > 11) targetYear++;

        const monthYearStr = `${months[targetMonth]} ${targetYear % 100}`;
        for (let page = 1; page <= 5; page++) {
          keysToRemove.push(`expenses_${monthYearStr}_${page}_${PAGE_SIZE}_tanggal_desc`);
          keysToRemove.push(`expenses_${monthYearStr}_${page}_${PAGE_SIZE}_tanggal_asc`);
        }
      }

      // Remove all identified keys
      cache.removeAll(keysToRemove);
    }
  } catch (e) {
    console.error("Cache error:", e);
  }
}

/**
 * Add index to speedup lookups
 */
function createIndexes() {
  // This function creates an in-memory index to speed up lookups
  // It can be called periodically or when the sheet changes significantly

  const sheet = getExpenseSheet();
  const lastRow = sheet.getLastRow();

  if (lastRow <= HEADER_ROW) {
    return; // No data to index
  }

  const cache = CacheService.getScriptCache();
  const indexData = {};

  // Build row ID index
  for (let i = HEADER_ROW + 1; i <= lastRow; i++) {
    // Store the existence of each row ID in the index
    indexData[`row_exists_${i}`] = "1";
  }

  // Store the index in cache
  try {
    cache.putAll(indexData);

    // Store the timestamp of when index was created
    cache.put("index_created", new Date().toISOString());

    // Store the last indexed row
    cache.put("last_indexed_row", lastRow.toString());
  } catch (e) {
    // If cache limit exceeded, just log and continue without indexing
    console.error("Cache limit exceeded when creating index:", e);
  }
}

/**
 * Format date to DD/MM/YYYY
 */
function formatDate(date) {
  if (!date || !(date instanceof Date)) {
    return "";
  }

  const day = date.getDate().toString().padStart(2, "0");
  const month = (date.getMonth() + 1).toString().padStart(2, "0");
  const year = date.getFullYear();

  return `${day}/${month}/${year}`;
}

/**
 * Parse date from DD/MM/YYYY format
 */
function parseDate(dateString) {
  if (!dateString) return null;

  const parts = dateString.split("/");
  if (parts.length !== 3) return null;

  const day = parseInt(parts[0], 10);
  const month = parseInt(parts[1], 10) - 1; // Months are 0-indexed in JS
  const year = parseInt(parts[2], 10);

  return new Date(year, month, day);
}

/**
 * Get total count of expenses
 */
function getExpenseCount() {
  // Try to get from cache first
  const cacheKey = "expense_count";
  const cachedData = getCachedData(cacheKey);

  if (cachedData) {
    return cachedData;
  }

  // Get cached sheet details if available
  const sheetDetails = getCachedData("sheet_details");
  let lastRow;

  if (sheetDetails && sheetDetails.lastRow !== undefined) {
    lastRow = sheetDetails.lastRow;
  } else {
    const sheet = getExpenseSheet();
    lastRow = sheet.getLastRow();
  }

  const count = lastRow > HEADER_ROW ? lastRow - HEADER_ROW : 0;

  const result = {
    status: "success",
    data: {
      count: count
    }
  };

  // Cache the result
  setCachedData(cacheKey, result);

  return result;
}

/**
 * Search expenses by query string
 */
function searchExpenses(query) {
  if (!query) {
    return {
      status: "error",
      message: "Search query is required"
    };
  }

  const sheet = getExpenseSheet();
  const data = sheet.getDataRange().getValues();
  const expenses = [];
  const queryLower = query.toLowerCase();

  // Skip header row
  for (let i = HEADER_ROW; i < data.length; i++) {
    const row = data[i];
    if (row[0]) { // Check if the row has data
      // Search in all fields
      const bulanTahun = String(row[COL_BULAN_TAHUN - 1]).toLowerCase();
      const tanggal = formatDate(row[COL_TANGGAL - 1]).toLowerCase();
      const keterangan = String(row[COL_KETERANGAN - 1]).toLowerCase();
      const jenis = String(row[COL_JENIS - 1]).toLowerCase();
      const jumlah = String(row[COL_JUMLAH - 1]);

      // Check if any field contains the query string
      if (bulanTahun.includes(queryLower) ||
        tanggal.includes(queryLower) ||
        keterangan.includes(queryLower) ||
        jenis.includes(queryLower) ||
        jumlah.includes(query)) {

        expenses.push({
          id: i + 1, // Row number as ID
          bulanTahun: row[COL_BULAN_TAHUN - 1],
          tanggal: formatDate(row[COL_TANGGAL - 1]),
          keterangan: row[COL_KETERANGAN - 1],
          jenis: row[COL_JENIS - 1],
          jumlah: row[COL_JUMLAH - 1]
        });
      }
    }
  }

  return {
    status: "success",
    data: expenses
  };
}

/**
 * Handle errors gracefully and return user-friendly messages
 */
function handleError(error, defaultMessage = "Terjadi kesalahan. Silakan coba lagi.") {
  console.error("Error:", error);

  // Map specific error messages to user-friendly ones
  if (error.message && error.message.includes("menghapus semua kolom non-beku")) {
    return {
      status: "error",
      message: "Tidak dapat menghapus kolom karena ada kolom yang terkunci/beku. Sudah diterapkan solusi alternatif."
    };
  }

  if (error.message && error.message.includes("Expense not found")) {
    return {
      status: "error",
      message: "Data pengeluaran tidak ditemukan. Pastikan ID yang Anda masukkan benar."
    };
  }

  return {
    status: "error",
    message: error.message || defaultMessage
  };
}

/**
 * Add example data to new sheet
 */
function addExampleData(sheet) {
  // Add example data
  const exampleData = [
    ["Desember 24", new Date(2024, 11, 29), "token 100k", "LISTRIK & AIR", 102750],
    ["Desember 24", new Date(2024, 11, 30), "Belanja Dapur", "BELANJA", 39500],
    ["Desember 24", new Date(2024, 11, 30), "Belanja ember, dingklik, serbet", "BELANJA", 24500],
    ["Desember 24", new Date(2024, 11, 30), "Terang Bulan", "JAJAN", 31000],
    ["Desember 24", new Date(2024, 11, 31), "bahan nasgor", "BELANJA", 10000],
    ["Desember 24", new Date(2024, 11, 31), "tabung dan gas", "BELANJA", 223000],
    ["Desember 24", new Date(2024, 11, 31), "beras", "BELANJA", 75000],
    ["Desember 24", new Date(2024, 11, 31), "Bakso", "BELANJA", 20000],
    ["Januari 25", new Date(2025, 0, 1), "belanja buah", "KEBUTUHAN", 34000],
  ];

  for (const row of exampleData) {
    sheet.appendRow(row);
  }
}

/**
 * For testing the API locally
 */
function testGetAllExpenses() {
  Logger.log(JSON.stringify(getAllExpenses()));
}

function testCreateExpense() {
  const newExpense = {
    bulanTahun: "Januari 25",
    tanggal: "05/01/2025",
    keterangan: "Test Expense",
    jenis: "TEST",
    jumlah: 50000
  };

  Logger.log(JSON.stringify(createExpense(newExpense)));
}

/**
 * Create indexes for faster lookups
 * Should be run periodically via a time-based trigger
 */
function triggerCreateIndexes() {
  createIndexes();
}

/**
 * Set up a trigger to automatically update indexes
 */
function setupTriggers() {
  // Delete existing triggers
  const triggers = ScriptApp.getProjectTriggers();
  for (let i = 0; i < triggers.length; i++) {
    if (triggers[i].getHandlerFunction() === 'triggerCreateIndexes') {
      ScriptApp.deleteTrigger(triggers[i]);
    }
  }

  // Create a new trigger that runs every hour
  ScriptApp.newTrigger('triggerCreateIndexes')
    .timeBased()
    .everyHours(1)
    .create();
}

/**
 * Debug function to check spreadsheet row content
 */
function debugGetRow(id) {
  try {
    const sheet = getExpenseSheet();
    const rowNum = parseInt(id);

    if (isNaN(rowNum) || rowNum <= 0) {
      return {
        status: "error",
        message: "Invalid row number"
      };
    }

    // Get basic sheet info
    const lastRow = sheet.getLastRow();
    const maxColumns = sheet.getMaxColumns();

    if (rowNum > lastRow) {
      return {
        status: "error",
        message: "Row number beyond sheet data range",
        details: {
          requestedRow: rowNum,
          lastRow: lastRow
        }
      };
    }

    // Get all data in the row
    const rowData = sheet.getRange(rowNum, 1, 1, maxColumns).getValues()[0];

    return {
      status: "success",
      data: {
        rowNumber: rowNum,
        values: rowData,
        isEmpty: rowData.every(cell => cell === "" || cell === null)
      }
    };
  } catch (e) {
    return {
      status: "error",
      message: e.message,
      stack: e.stack
    };
  }
}

/**
 * Fixes potential issues with row data in the sheet
 */
function repairSheet() {
  try {
    const sheet = getExpenseSheet();
    const lastRow = sheet.getLastRow();
    const nonEmptyRows = [];
    let emptyRowCount = 0;

    // Find non-empty rows and count empty ones
    for (let i = HEADER_ROW + 1; i <= lastRow; i++) {
      const rowData = sheet.getRange(i, 1, 1, 5).getValues()[0];
      const isEmpty = rowData.every(cell => cell === "" || cell === null);

      if (!isEmpty) {
        nonEmptyRows.push({
          rowNum: i,
          data: rowData
        });
      } else {
        emptyRowCount++;
      }
    }

    // Only rebuild if we found empty rows
    if (emptyRowCount > 0) {
      // Clear all data (except header)
      if (lastRow > HEADER_ROW) {
        sheet.getRange(HEADER_ROW + 1, 1, lastRow - HEADER_ROW, 5).clearContent();
      }

      // Re-add non-empty data
      let newRowNum = HEADER_ROW + 1;
      for (const row of nonEmptyRows) {
        sheet.getRange(newRowNum, 1, 1, 5).setValues([row.data]);
        newRowNum++;
      }

      // Rebuild index
      createIndexes();

      // Clear cache
      clearCache();

      return {
        status: "success",
        message: `Sheet berhasil diperbaiki. ${emptyRowCount} baris kosong dihapus.`,
        details: {
          emptyRowsRemoved: emptyRowCount,
          dataRowsPreserved: nonEmptyRows.length
        }
      };
    } else {
      return {
        status: "success",
        message: "Sheet tidak memerlukan perbaikan. Tidak ditemukan baris kosong."
      };
    }
  } catch (e) {
    console.error("Error saat memperbaiki sheet:", e);
    return {
      status: "error",
      message: "Gagal memperbaiki sheet: " + e.message
    };
  }
}

/**
 * Get expenses by month and year with pagination
 */
function getExpensesByMonth(monthYear, page = 1, pageSize = PAGE_SIZE, sortBy = "tanggal", sortDir = "desc") {
  // Try to get from cache first
  const cacheKey = `expenses_${monthYear}_${page}_${pageSize}_${sortBy}_${sortDir}`;
  const cachedData = getCachedData(cacheKey);

  if (cachedData) {
    return cachedData;
  }

  const sheet = getExpenseSheet();
  const lastRow = sheet.getLastRow();

  // Get all data - we need to filter by month/year
  let dataRange;
  let allExpenses = [];

  if (lastRow > HEADER_ROW) {
    // Load all data - we'll filter it for the specific month
    dataRange = sheet.getRange(HEADER_ROW + 1, 1, lastRow - HEADER_ROW, 5).getValues();

    // Process the data and filter by monthYear
    for (let i = 0; i < dataRange.length; i++) {
      const row = dataRange[i];
      if (row[0] && row[0] === monthYear) { // Check if bulanTahun matches
        allExpenses.push({
          id: HEADER_ROW + i + 1, // Row number as ID
          bulanTahun: row[COL_BULAN_TAHUN - 1],
          tanggal: formatDate(row[COL_TANGGAL - 1]),
          keterangan: row[COL_KETERANGAN - 1],
          jenis: row[COL_JENIS - 1],
          jumlah: row[COL_JUMLAH - 1]
        });
      }
    }

    // Apply sorting
    if (sortBy) {
      allExpenses.sort((a, b) => {
        let aVal = a[sortBy];
        let bVal = b[sortBy];

        // Special handling for dates
        if (sortBy === "tanggal") {
          aVal = new Date(aVal.split("/").reverse().join("-"));
          bVal = new Date(bVal.split("/").reverse().join("-"));
        }

        if (sortDir.toLowerCase() === "asc") {
          return aVal > bVal ? 1 : -1;
        } else {
          return aVal < bVal ? 1 : -1;
        }
      });
    }
  }

  // Apply pagination
  const totalCount = allExpenses.length;
  const startIndex = (page - 1) * pageSize;
  const endIndex = Math.min(startIndex + pageSize, totalCount);
  const paginatedExpenses = allExpenses.slice(startIndex, endIndex);

  // Calculate pagination metadata
  const totalPages = Math.ceil(totalCount / pageSize);

  const result = {
    status: "success",
    data: paginatedExpenses,
    pagination: {
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
      totalCount: totalCount,
      hasNextPage: page < totalPages,
      hasPrevPage: page > 1
    }
  };

  // Cache the result
  setCachedData(cacheKey, result);

  return result;
}