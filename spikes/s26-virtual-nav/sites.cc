// S26 (T-176): call sites for timing M-. and M-?, copied into the project copy as
// src/s26_sites.cc with main.cc's compile command. Spike code, never promoted.
// RMO-drafts calls its virtual methods only inside templates (an `Oracle` parameter),
// where clangd cannot resolve them; these calls go through a concrete base reference.
#include <rmo/ropt/metric.h>
#include <rmo/ropt/oracle.h>

namespace s26
{
double free_control(double x)
{
    return 2 * x;
}

double through_base(const rmo::MetricBase& m, const dealii::Vector<double>& u)
{
    const double a = m.inner(u, u);  // V1: a virtual call through a base reference
    const double b = m.norm(u);  // C1: a non-virtual member function
    return a + b + free_control(a);  // C2: a free function
}
}  // namespace s26
