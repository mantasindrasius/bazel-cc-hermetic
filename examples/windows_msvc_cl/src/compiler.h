#pragma once
// clang also defines _MSC_VER when it builds for the MSVC ABI, so a clang build must fail here.
#if !defined(_MSC_VER) || defined(__clang__)
#error "built with another compiler than Microsoft's"
#endif
